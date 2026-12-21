//! 栈级配置检查（`wist-stackcheck`，gateway-stack）。
//!
//! 判据的**逻辑**全在 `wist-stackcheck-core`；本栈提供：
//! - `sys/setting/schema.yml`（路径 / 渲染对 / 身份文件 / TLS 面 / 域名 / 变量关系）；
//! - gateway 专属判据：`package.*` / `knowledge.*` / `identity.*` / `prereq.*` / `layout.*`；
//! - [`run_with`] 的编排。
//!
//! 输出对齐 `gops run diagnose` 的 Flow Result v1（`schema_version` + `checks[]`）。

pub mod checks;
pub mod data_plane;

pub use wist_stackcheck_core::checks::*;
pub use wist_stackcheck_core::schema::{self as schema_api, Schema};
pub use wist_stackcheck_core::{Finding, Options, Stack, Status, has_blocking_failure, worst};

/// 跑本栈的全部检查。顺序固定（输出可 diff、可回归）。
pub fn run_with(stack: &Stack, options: &Options) -> Vec<Finding> {
    let vars = Vars::load(stack);
    // 契约读不到时 `values.*` 已经报 `values.schema`（阻断）；这里退化成空契约，
    // 各判据各自「未声明即跳过」，不在每条上再刷一遍「读不到契约」。
    let schema = schema_api::load(stack).unwrap_or_default();

    let mut out = Vec::new();
    // 前置条件放最前：它是「后面这些能不能成立」的前提。
    if options.wants("prereq") {
        out.extend(prereq_toolchain(&schema));
        out.extend(prereq_container_gid(stack));
        out.extend(checks::prereq_tls_san(stack));
    }
    if options.wants("values") {
        out.extend(wist_stackcheck_core::values::group(stack, &vars));
    }
    // 闸门模式（localize 末尾）与 diagnose 第二轮跳过：见 core 的 `stamp::SKIP_ENV`。
    if options.wants("stamp") && !wist_stackcheck_core::stamp::skipped() {
        out.extend(wist_stackcheck_core::stamp::group(stack));
    }
    if options.wants("layout") {
        out.extend(bind_source_type(stack));
        out.extend(checks::wparse_conf_legacy_admin_api(stack));
    }
    if options.wants("package") {
        out.extend(checks::package_dir_consistency(stack));
        out.extend(checks::package_pairing(stack));
    }
    if options.wants("render") {
        out.extend(render_freshness(stack, &schema));
        out.extend(render_placeholders(stack, &schema));
    }
    if options.wants("secret") {
        out.extend(secret_perms(stack, &schema));
        out.extend(private_key_mode(stack, &schema));
    }
    if options.wants("identity") {
        out.extend(checks::identity_paths(stack));
    }
    if options.wants("knowledge") {
        out.extend(checks::initial_knowledge_layout(stack));
    }
    if options.wants("tls") {
        out.extend(tls_certificate(stack, &vars, &schema));
    }
    if options.wants("port") {
        out.push(wist_stackcheck_core::net::port_unique(stack, &vars));
        out.extend(ports_available(stack, &vars, &schema));
    }

    // `dns.face` 要网络，且解析超时不可控 —— 只在显式 `--only dns` 时跑。
    if options.only.as_deref() == Some("dns") {
        out.push(wist_stackcheck_core::net::dns_faces(stack, &vars));
    }
    if options.wants("image") {
        out.extend(image_reachable(stack, &vars, &schema, options.offline));
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_prefix_runs_one_group_only() {
        let root =
            std::env::temp_dir().join(format!("wist-stackcheck-only-{}", std::process::id()));
        std::fs::create_dir_all(&root).unwrap();
        let stack = Stack::new(&root);

        let findings = run_with(
            &stack,
            &Options {
                offline: true,
                only: Some("render".to_string()),
            },
        );
        assert!(
            findings
                .iter()
                .all(|finding| finding.code.starts_with("render.")),
            "{findings:#?}"
        );
        let _ = std::fs::remove_dir_all(&root);
    }
}

//! 数据面配置自检（`wist-stackcheck data-plane`）。
//!
//! 原先是 `scripts/check-data-plane.sh` 里的全部逻辑；现在脚本只是薄壳（挑平台预编译件 /
//! cargo 回落），镜像解析、docker 调用、工作根状态判定与退出码映射都在这里。
//!
//! 判据**仍然在引擎**（`wparse check`，见 wp-labs/warp-parse#375），本模块不重新实现规则，
//! 只负责：用新镜像、在 pull/up 之前、把种子与工作根各跑一次，失败即阻断 localize。
//!
//! 跑一次性的命令行容器：只读挂载、无网络、跑完即删。检查两棵树：
//! - 种子 `sys/data-plane`（随包发布；CI 也用它）；
//! - 工作根 `data-plane-run/work`（骨架完整才查）—— 未初始化的空壳跳过，
//!   半初始化直接报错退出，不交给引擎产生晦涩的资源读取错误。

use std::ffi::OsString;
use std::fs;
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode, Stdio};

pub const USAGE: &str = "\
wist-stackcheck data-plane — 数据面配置自检（gateway-stack）

跑一次性的命令行容器：只读挂载、无网络、跑完即删。检查两棵树：
  · 种子 sys/data-plane（随包发布；CI 也用它）
  · 工作根 data-plane-run/work（骨架完整才查）—— 未初始化的空壳跳过（种子已单独查过），
    半初始化则直接报错退出（不交给引擎产生晦涩错误）

用法：
  wist-stackcheck data-plane [--root <栈根>] [--image <ref>] [--seed <dir>] [--work <dir>]

选项：
  --root <dir>   栈根（默认 = 当前目录；wrapper 会传入脚本所在栈根）
  --image <ref>  覆盖检查镜像（缺省从 <栈根>/.env 的 WARP_SPC / WPARSE_TAG 解析）
  --seed <dir>   种子目录（缺省 <栈根>/sys/data-plane）
  --work <dir>   工作根目录（缺省 <栈根>/data-plane-run/work）
  -V, --version  打印版本
  -h, --help     本帮助

退出码：
  0  检查通过，或按规则跳过（本机 docker 不可用 / 镜像还没有 check 子命令）
  1  配置检查失败、镜像拉取失败、工作根半初始化、或解析不到镜像
  2  参数错误
";

struct Options {
    root: PathBuf,
    image: Option<String>,
    seed: PathBuf,
    work: PathBuf,
}

enum ParseOutcome {
    Run(Options),
    Help,
    Version,
}

fn next_value(args: &mut impl Iterator<Item = String>, what: &str) -> Result<String, String> {
    args.next().ok_or_else(|| what.to_string())
}

fn parse_args(mut args: impl Iterator<Item = String>) -> Result<ParseOutcome, String> {
    let mut root = PathBuf::from(".");
    let mut image = None;
    let mut seed: Option<PathBuf> = None;
    let mut work: Option<PathBuf> = None;

    while let Some(arg) = args.next() {
        match arg.as_str() {
            "-h" | "--help" => return Ok(ParseOutcome::Help),
            "-V" | "--version" => return Ok(ParseOutcome::Version),
            "--root" => root = PathBuf::from(next_value(&mut args, "--root 需要一个路径")?),
            "--image" => image = Some(next_value(&mut args, "--image 需要一个值")?),
            "--seed" => seed = Some(PathBuf::from(next_value(&mut args, "--seed 需要一个值")?)),
            "--work" => work = Some(PathBuf::from(next_value(&mut args, "--work 需要一个值")?)),
            other => return Err(format!("未知参数：{other}（见 --help）")),
        }
    }

    let seed = seed.unwrap_or_else(|| root.join("sys/data-plane"));
    let work = work.unwrap_or_else(|| root.join("data-plane-run/work"));
    Ok(ParseOutcome::Run(Options {
        root,
        image,
        seed,
        work,
    }))
}

/// 从 `.env` 文本里取一个键（与原 shell 的 `env_get` 同口径：只看行首、取第一次出现、
/// 剥掉首尾双引号；没这个键 → None）。
fn parse_env_value(text: &str, key: &str) -> Option<String> {
    let prefix = format!("{key}=");
    text.lines().find_map(|line| {
        line.strip_prefix(&prefix).map(|value| {
            let value = value.strip_prefix('"').unwrap_or(value);
            let value = value.strip_suffix('"').unwrap_or(value);
            value.to_string()
        })
    })
}

fn read_env_file(env_file: &Path) -> io::Result<String> {
    fs::read_to_string(env_file)
}

/// 解析检查镜像：显式 `--image` 优先（空串等同未指定）；否则从 `.env` 取
/// `WARP_SPC` / `WPARSE_TAG` 拼 `warp-parse` 镜像。
fn resolve_image(image_override: Option<&str>, env_text: Option<&str>) -> Result<String, String> {
    if let Some(image) = image_override.filter(|value| !value.is_empty()) {
        return Ok(image.to_string());
    }
    let spc = env_text
        .and_then(|text| parse_env_value(text, "WARP_SPC"))
        .unwrap_or_default();
    let tag = env_text
        .and_then(|text| parse_env_value(text, "WPARSE_TAG"))
        .unwrap_or_default();
    if spc.is_empty() || tag.is_empty() {
        return Err(
            "错误：.env 里缺 WARP_SPC / WPARSE_TAG，解析不到镜像；先 `gops sys localize`，或用 --image 指定"
                .to_string(),
        );
    }
    Ok(format!("{spc}/warp-parse:{tag}"))
}

struct Endpoints {
    vm: String,
    gateway: String,
}

impl Endpoints {
    fn resolve(vm: Option<String>, gateway: Option<String>) -> Self {
        let pick = |value: Option<String>, default: &str| {
            value
                .filter(|value| !value.is_empty())
                .unwrap_or_else(|| default.to_string())
        };
        Self {
            vm: pick(vm, "http://victoria-metrics:8428"),
            gateway: pick(gateway, "http://gateway:3001"),
        }
    }

    fn from_env() -> Self {
        Self::resolve(
            std::env::var("WPARSE_VM_ENDPOINT").ok(),
            std::env::var("WPARSE_GATEWAY_ENDPOINT").ok(),
        )
    }
}

struct CheckRequest<'a> {
    env_file: Option<&'a Path>,
    endpoints: &'a Endpoints,
    host_dir: &'a Path,
    container_dir: &'a str,
    image: &'a str,
}

trait Docker {
    fn available(&self) -> bool;
    fn image_exists(&self, image: &str) -> bool;
    fn pull(&self, image: &str) -> bool;
    fn supports_check(&self, env_file: Option<&Path>, image: &str) -> bool;
    fn run_check(&self, request: &CheckRequest<'_>) -> Result<i32, String>;
}

/// 执行一个只关心成败的命令，stdout/stderr 全吞掉（启动失败也当成 false）。
fn quiet_success(mut command: Command) -> bool {
    command
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|status| status.success())
        .unwrap_or(false)
}

struct RealDocker;

impl Docker for RealDocker {
    fn available(&self) -> bool {
        let mut command = Command::new("docker");
        command.arg("info");
        quiet_success(command)
    }

    fn image_exists(&self, image: &str) -> bool {
        let mut command = Command::new("docker");
        command.args(["image", "inspect", image]);
        quiet_success(command)
    }

    fn pull(&self, image: &str) -> bool {
        // stdout 吞掉（与 shell 的 `>/dev/null` 一致），stderr 留给用户看进度/错误。
        Command::new("docker")
            .args(["pull", image])
            .stdout(Stdio::null())
            .status()
            .map(|status| status.success())
            .unwrap_or(false)
    }

    fn supports_check(&self, env_file: Option<&Path>, image: &str) -> bool {
        let mut command = Command::new("docker");
        command.args(check_help_args(env_file, image));
        quiet_success(command)
    }

    fn run_check(&self, request: &CheckRequest<'_>) -> Result<i32, String> {
        let status = Command::new("docker")
            .args(run_check_args(request))
            .status()
            .map_err(|err| format!("无法执行 docker：{err}"))?;
        if status.success() {
            Ok(0)
        } else {
            Ok(status.code().unwrap_or(255))
        }
    }
}

fn base_run_args() -> Vec<OsString> {
    ["run", "--rm", "--network", "none", "--entrypoint", "wparse"]
        .into_iter()
        .map(OsString::from)
        .collect()
}

fn check_help_args(env_file: Option<&Path>, image: &str) -> Vec<OsString> {
    let mut args = base_run_args();
    if let Some(path) = env_file {
        args.push(OsString::from("--env-file"));
        args.push(path.as_os_str().to_os_string());
    }
    args.push(OsString::from(image));
    args.push(OsString::from("check"));
    args.push(OsString::from("--help"));
    args
}

fn run_check_args(request: &CheckRequest<'_>) -> Vec<OsString> {
    let mut args = base_run_args();
    if let Some(path) = request.env_file {
        args.push(OsString::from("--env-file"));
        args.push(path.as_os_str().to_os_string());
    }
    args.push(OsString::from("-e"));
    args.push(OsString::from(format!(
        "WPARSE_VM_ENDPOINT={}",
        request.endpoints.vm
    )));
    args.push(OsString::from("-e"));
    args.push(OsString::from(format!(
        "WPARSE_GATEWAY_ENDPOINT={}",
        request.endpoints.gateway
    )));

    let mut mount = request.host_dir.as_os_str().to_os_string();
    mount.push(format!(":{}:ro", request.container_dir));
    args.push(OsString::from("-v"));
    args.push(mount);

    args.push(OsString::from(request.image));
    args.push(OsString::from("check"));
    args.push(OsString::from("--work-root"));
    args.push(OsString::from(request.container_dir));
    args
}

#[derive(Debug, PartialEq, Eq)]
enum WorkState {
    Missing,
    Empty,
    Ready,
    Partial(Vec<String>),
    NotDir,
    Unreadable(String),
}

impl WorkState {
    fn detail(&self) -> String {
        match self {
            WorkState::Ready => "完整".to_string(),
            WorkState::Missing => "目录不存在".to_string(),
            WorkState::Empty => "目录为空（没有种子骨架）".to_string(),
            WorkState::NotDir => "不是目录".to_string(),
            WorkState::Unreadable(reason) => format!("无法读取：{reason}"),
            WorkState::Partial(missing) => format!("缺少 {}", missing.join(" ")),
        }
    }
}

/// `Path::exists()` 会把权限错误也吞成 false（从而被当成“未初始化”静默跳过）；
/// 这里区分「真的不存在」与「读不了」，后者要明确报错。
fn metadata_if_exists(path: &Path) -> Result<Option<fs::Metadata>, String> {
    match fs::metadata(path) {
        Ok(metadata) => Ok(Some(metadata)),
        Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(None),
        Err(err) => Err(format!("{}：{err}", path.display())),
    }
}

/// 工作根 / 种子状态判定：判据是容器入口首次铺开的骨架（见 `sys/docker-compose.yml`
/// 的 wparse command）。
///
/// - `Missing` / `Empty`：还没被容器铺过种子（`init-wparse-admin` 只预建嵌套挂载点），跳过；
/// - `Ready`：种子骨架完整，交给 `wparse check`；
/// - `Partial`：半初始化（铺种子中途失败 / 被手工删改）：直接报错退出，
///   不能喂给 check 报晦涩的资源读取失败，也不能静默跳过；
/// - `NotDir` / `Unreadable`：路径不是目录 / 权限等导致无法判定，报错退出。
fn work_root_state(root: &Path) -> WorkState {
    const DIRS: [&str; 4] = ["conf", "connectors", "models", "topology"];

    let root_meta = match metadata_if_exists(root) {
        Ok(Some(metadata)) => metadata,
        Ok(None) => return WorkState::Missing,
        Err(reason) => return WorkState::Unreadable(reason),
    };
    if !root_meta.is_dir() {
        return WorkState::NotDir;
    }

    let mut seen = false;
    for dir in DIRS {
        match metadata_if_exists(&root.join(dir)) {
            Ok(Some(_)) => seen = true,
            Ok(None) => {}
            Err(reason) => return WorkState::Unreadable(reason),
        }
    }
    match metadata_if_exists(&root.join("wparse.local.toml")) {
        Ok(Some(_)) => seen = true,
        Ok(None) => {}
        Err(reason) => return WorkState::Unreadable(reason),
    }
    if !seen {
        return WorkState::Empty;
    }

    let mut missing = Vec::new();
    for dir in DIRS {
        match metadata_if_exists(&root.join(dir)) {
            Ok(Some(metadata)) if metadata.is_dir() => {}
            Ok(_) => missing.push(format!("{dir}/")),
            Err(reason) => return WorkState::Unreadable(reason),
        }
    }
    match metadata_if_exists(&root.join("conf/wparse.toml")) {
        Ok(Some(metadata)) if metadata.is_file() => {}
        Ok(_) => missing.push("conf/wparse.toml".to_string()),
        Err(reason) => return WorkState::Unreadable(reason),
    }
    if missing.is_empty() {
        WorkState::Ready
    } else {
        WorkState::Partial(missing)
    }
}

fn is_work_root_error(state: &WorkState) -> bool {
    matches!(
        state,
        WorkState::Partial(_) | WorkState::NotDir | WorkState::Unreadable(_)
    )
}

fn report_work_root_error(state: &WorkState, path: &Path, err: &mut dyn Write) {
    match state {
        WorkState::Partial(missing) => {
            let _ = writeln!(
                err,
                "错误：工作根处于半初始化状态，拒绝数据面检查：{}",
                path.display()
            );
            let _ = writeln!(err, "      缺少：{}", missing.join(" "));
            let _ = writeln!(
                err,
                "      处置：启动 wparse 仅恢复缺失的种子目录。已有目录内缺失的文件需重新发布或从备份恢复，再重跑检查"
            );
        }
        WorkState::NotDir => {
            let _ = writeln!(
                err,
                "错误：工作根不是目录，拒绝数据面检查：{}",
                path.display()
            );
            let _ = writeln!(err, "      处置：检查 --work 参数或挂载配置，再重跑");
        }
        WorkState::Unreadable(reason) => {
            let _ = writeln!(
                err,
                "错误：无法读取工作根状态，拒绝数据面检查：{}",
                path.display()
            );
            let _ = writeln!(err, "      原因：{reason}");
            let _ = writeln!(err, "      处置：检查该目录的权限与挂载配置，再重跑");
        }
        _ => {}
    }
}

fn run_check_tree(
    docker: &dyn Docker,
    request: &CheckRequest<'_>,
    description: &str,
    out: &mut dyn Write,
    err: &mut dyn Write,
) -> bool {
    let _ = writeln!(out, "   - {description}：{}", request.host_dir.display());
    let rc = match docker.run_check(request) {
        Ok(rc) => rc,
        Err(reason) => {
            let _ = writeln!(err, "错误：数据面配置检查无法执行：{reason}");
            let _ = writeln!(err, "      处置：确认 docker 可用、镜像完整，再重跑");
            return false;
        }
    };
    if rc == 0 {
        return true;
    }

    match rc {
        1 => {
            let _ = writeln!(
                err,
                "错误：数据面配置有语义问题（check 退出码 1）—— 常见：同一个 oml matcher 被两个 sink 分组绑定（引擎不报错、只静默丢 OML 富化）"
            );
        }
        2 => {
            let _ = writeln!(
                err,
                "错误：数据面配置加载失败（check 退出码 2）—— 常见：${{VAR}} 解析不到 / endpoint 不是 http(s) / wparse.local.toml 写错"
            );
        }
        other => {
            let _ = writeln!(err, "错误：数据面配置检查未通过（check 退出码 {other}）");
        }
    }
    let _ = writeln!(
        err,
        "      处置：按上面引擎输出改配置——种子与工作根都要改，再重跑"
    );
    false
}

fn run_with(
    docker: &dyn Docker,
    options: &Options,
    endpoints: &Endpoints,
    out: &mut dyn Write,
    err: &mut dyn Write,
) -> u8 {
    // 工作根 / 种子骨架是纯本地判定，放在 docker 探测之前：半初始化 / 错路径 / 坏包
    // 即使 docker 不可用也要明确报错，不能因为“本地开发跳过 docker”而被静默放过。
    let work_state = work_root_state(&options.work);
    if is_work_root_error(&work_state) {
        report_work_root_error(&work_state, &options.work, err);
        return 1;
    }

    // 种子必须在启动容器前校验：docker 对缺失的 `-v` 宿主源不报错，会以 root 建一个同名目录，
    // 反而把宿主工作区弄脏。
    let seed_state = work_root_state(&options.seed);
    if !matches!(seed_state, WorkState::Ready) {
        let _ = writeln!(
            err,
            "错误：种子目录不完整，无法执行数据面检查：{}",
            options.seed.display()
        );
        let _ = writeln!(err, "      原因：{}", seed_state.detail());
        let _ = writeln!(
            err,
            "      处置：确认部署包完整（sys/data-plane 随包发布），或检查 git 工作区后再重跑"
        );
        return 1;
    }

    // 没有 docker（或 daemon 没起）就没法跑引擎的判据：本地开发不该被拦，但要**说出来**。
    // 部署机上 ⑥ `gops sys perms --apply` 已经用过 compose，daemon 一定在 —— 这里不会误跳过。
    if !docker.available() {
        let _ = writeln!(
            out,
            "skip: 本机 docker 不可用（没装 / daemon 没起），跳过数据面配置检查（localize ⑦ 与 CI 会跑）"
        );
        return 0;
    }

    let env_path = options.root.join(".env");
    let env_file = match metadata_if_exists(&env_path) {
        Ok(Some(metadata)) if metadata.is_file() => Some(env_path),
        Ok(_) => None,
        Err(reason) => {
            let _ = writeln!(
                err,
                "错误：无法读取 {} 的状态：{reason}",
                env_path.display()
            );
            return 1;
        }
    };
    let override_image = options.image.as_deref().filter(|value| !value.is_empty());
    let env_text = if override_image.is_none() {
        match env_file.as_deref() {
            Some(path) => match read_env_file(path) {
                Ok(text) => Some(text),
                Err(error) => {
                    let _ = writeln!(err, "错误：读取 {} 失败：{error}", path.display());
                    return 1;
                }
            },
            None => None,
        }
    } else {
        None
    };

    let image = match resolve_image(override_image, env_text.as_deref()) {
        Ok(image) => image,
        Err(message) => {
            let _ = writeln!(err, "{message}");
            return 1;
        }
    };
    let _ = writeln!(out, "== 数据面配置检查：{image}");

    if !docker.image_exists(&image) {
        let _ = writeln!(out, "   本机没有该镜像，先拉取（与升级的 pull 共用缓存）");
        if !docker.pull(&image) {
            let _ = writeln!(
                err,
                "错误：镜像拉不下来，无法验证数据面配置（部署时同样缺它）：{image}"
            );
            return 1;
        }
    }

    // 特性探测：没有 `check` 子命令的老镜像直接跳过（不阻塞升级，也不再需要改脚本）。
    if !docker.supports_check(env_file.as_deref(), &image) {
        let _ = writeln!(
            out,
            "skip: 该镜像的 wparse 还没有 check 子命令（wp-labs/warp-parse#375）；升 WPARSE_TAG 后自动生效"
        );
        return 0;
    }

    let ready = match &work_state {
        WorkState::Missing | WorkState::Empty => {
            let _ = writeln!(
                out,
                "   - 工作根尚未初始化（首次安装 / 还没起过容器），跳过：{}",
                options.work.display()
            );
            false
        }
        WorkState::Ready => true,
        other => {
            // 上面已经拦过错误态；这里只做防御，避免以后加新状态时静默放过。
            report_work_root_error(other, &options.work, err);
            return 1;
        }
    };

    let seed_request = CheckRequest {
        env_file: env_file.as_deref(),
        endpoints,
        host_dir: &options.seed,
        container_dir: "/check",
        image: &image,
    };
    if !run_check_tree(docker, &seed_request, "种子（随包发布）", out, err) {
        return 1;
    }
    if ready {
        let work_request = CheckRequest {
            env_file: env_file.as_deref(),
            endpoints,
            host_dir: &options.work,
            container_dir: "/work",
            image: &image,
        };
        if !run_check_tree(
            docker,
            &work_request,
            "运行态工作根（含历史残留）",
            out,
            err,
        ) {
            return 1;
        }
    }

    let _ = writeln!(out, "== 数据面配置检查通过");
    0
}

pub fn run_cli(args: impl Iterator<Item = String>) -> ExitCode {
    let outcome = match parse_args(args) {
        Ok(outcome) => outcome,
        Err(message) => {
            eprintln!("{message}\n\n{USAGE}");
            return ExitCode::from(2);
        }
    };

    match outcome {
        ParseOutcome::Help => {
            print!("{USAGE}");
            ExitCode::SUCCESS
        }
        ParseOutcome::Version => {
            println!(
                "wist-stackcheck {} (gateway-stack)",
                env!("CARGO_PKG_VERSION")
            );
            ExitCode::SUCCESS
        }
        ParseOutcome::Run(options) => {
            let endpoints = Endpoints::from_env();
            let stdout = std::io::stdout();
            let mut out = stdout.lock();
            let stderr = std::io::stderr();
            let mut err = stderr.lock();
            ExitCode::from(run_with(
                &RealDocker,
                &options,
                &endpoints,
                &mut out,
                &mut err,
            ))
        }
    }
}

#[cfg(test)]
mod tests {
    use std::cell::RefCell;
    use std::sync::atomic::{AtomicUsize, Ordering};

    use super::*;

    static NEXT_TEMP: AtomicUsize = AtomicUsize::new(0);

    struct TempRoot {
        path: PathBuf,
    }

    impl TempRoot {
        fn new(name: &str) -> Self {
            let id = NEXT_TEMP.fetch_add(1, Ordering::Relaxed);
            let path =
                std::env::temp_dir().join(format!("wist-dp-{name}-{}-{id}", std::process::id()));
            let _ = fs::remove_dir_all(&path);
            fs::create_dir_all(&path).unwrap();
            Self { path }
        }

        fn path(&self) -> &Path {
            &self.path
        }
    }

    impl Drop for TempRoot {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.path);
        }
    }

    fn ready_work(path: &Path) {
        for dir in ["conf", "connectors", "models", "topology"] {
            fs::create_dir_all(path.join(dir)).unwrap();
        }
        fs::write(path.join("conf/wparse.toml"), "version = \"1.0\"\n").unwrap();
    }

    fn options_for(root: &Path) -> Options {
        let seed = root.join("sys/data-plane");
        ready_work(&seed);
        Options {
            root: root.to_path_buf(),
            image: Some("example.test/warp-parse:fake".to_string()),
            seed,
            work: root.join("data-plane-run/work"),
        }
    }

    #[derive(Default)]
    struct FakeDocker {
        available: bool,
        image_exists: bool,
        pull_ok: bool,
        supports_check: bool,
        check_rcs: RefCell<Vec<i32>>,
        check_error: Option<String>,
        calls: RefCell<Vec<String>>,
    }

    impl FakeDocker {
        fn calls(&self) -> Vec<String> {
            self.calls.borrow().clone()
        }

        fn record(&self, call: String) {
            self.calls.borrow_mut().push(call);
        }
    }

    impl Docker for FakeDocker {
        fn available(&self) -> bool {
            self.record("info".to_string());
            self.available
        }

        fn image_exists(&self, image: &str) -> bool {
            self.record(format!("image inspect {image}"));
            self.image_exists
        }

        fn pull(&self, image: &str) -> bool {
            self.record(format!("pull {image}"));
            self.pull_ok
        }

        fn supports_check(&self, env_file: Option<&Path>, image: &str) -> bool {
            self.record(format!(
                "probe env_file={} image={image}",
                env_file.is_some()
            ));
            self.supports_check
        }

        fn run_check(&self, request: &CheckRequest<'_>) -> Result<i32, String> {
            self.record(format!(
                "check host={} mount={} env_file={} vm={} gateway={}",
                request.host_dir.display(),
                request.container_dir,
                request.env_file.is_some(),
                request.endpoints.vm,
                request.endpoints.gateway
            ));
            if let Some(reason) = &self.check_error {
                return Err(reason.clone());
            }
            let mut rcs = self.check_rcs.borrow_mut();
            if rcs.is_empty() {
                Ok(0)
            } else {
                Ok(rcs.remove(0))
            }
        }
    }

    fn run(docker: &FakeDocker, options: &Options, endpoints: &Endpoints) -> (u8, String, String) {
        let mut out = Vec::new();
        let mut err = Vec::new();
        let code = run_with(docker, options, endpoints, &mut out, &mut err);
        (
            code,
            String::from_utf8(out).unwrap(),
            String::from_utf8(err).unwrap(),
        )
    }

    fn default_endpoints() -> Endpoints {
        Endpoints::resolve(None, None)
    }

    #[test]
    fn work_state_missing_empty_ready_partial_not_dir() {
        let temp = TempRoot::new("state");
        let work = temp.path().join("work");

        assert_eq!(work_root_state(&work), WorkState::Missing);

        fs::create_dir_all(work.join("identity")).unwrap();
        fs::create_dir_all(work.join("data")).unwrap();
        assert_eq!(work_root_state(&work), WorkState::Empty);

        ready_work(&work);
        assert_eq!(work_root_state(&work), WorkState::Ready);

        fs::remove_dir_all(work.join("models")).unwrap();
        fs::remove_dir_all(work.join("topology")).unwrap();
        assert_eq!(
            work_root_state(&work),
            WorkState::Partial(vec!["models/".into(), "topology/".into()])
        );

        fs::remove_file(work.join("conf/wparse.toml")).unwrap();
        assert_eq!(
            work_root_state(&work),
            WorkState::Partial(vec![
                "models/".into(),
                "topology/".into(),
                "conf/wparse.toml".into()
            ])
        );

        let local_only = temp.path().join("local-only");
        fs::create_dir_all(&local_only).unwrap();
        fs::write(local_only.join("wparse.local.toml"), "x").unwrap();
        assert_eq!(
            work_root_state(&local_only),
            WorkState::Partial(vec![
                "conf/".into(),
                "connectors/".into(),
                "models/".into(),
                "topology/".into(),
                "conf/wparse.toml".into()
            ])
        );

        let file_as_dir = temp.path().join("file-as-dir");
        fs::create_dir_all(file_as_dir.join("conf")).unwrap();
        fs::write(file_as_dir.join("conf/wparse.toml"), "x").unwrap();
        fs::create_dir_all(file_as_dir.join("connectors")).unwrap();
        fs::create_dir_all(file_as_dir.join("topology")).unwrap();
        fs::write(file_as_dir.join("models"), "x").unwrap();
        assert_eq!(
            work_root_state(&file_as_dir),
            WorkState::Partial(vec!["models/".into()])
        );

        let file = temp.path().join("not-a-dir");
        fs::write(&file, "x").unwrap();
        assert_eq!(work_root_state(&file), WorkState::NotDir);
    }

    #[test]
    fn env_value_matches_shell_semantics() {
        let text =
            "WARP_SPC=registry.example/cloud\nWPARSE_TAG=\"0.41.0-alpha\"\nWARP_SPC=second\n";
        assert_eq!(
            parse_env_value(text, "WARP_SPC").as_deref(),
            Some("registry.example/cloud")
        );
        assert_eq!(
            parse_env_value(text, "WPARSE_TAG").as_deref(),
            Some("0.41.0-alpha")
        );
        assert_eq!(parse_env_value(text, "MISSING"), None);
        assert_eq!(
            parse_env_value("KEY=a=b=c\n", "KEY").as_deref(),
            Some("a=b=c")
        );
        assert_eq!(parse_env_value("KEY='x'\n", "KEY").as_deref(), Some("'x'"));
        assert_eq!(parse_env_value("KEY=\n", "KEY").as_deref(), Some(""));
        assert_eq!(parse_env_value("KEY=\"\"\n", "KEY").as_deref(), Some(""));
        assert_eq!(parse_env_value(" KEY=1\n", "KEY"), None);
        assert_eq!(
            parse_env_value("KEY=\"v\"\r\n", "KEY").as_deref(),
            Some("v")
        );

        let temp = TempRoot::new("env-file");
        assert!(read_env_file(&temp.path().join("none")).is_err());
        let env = temp.path().join(".env");
        fs::write(&env, "A=1\n").unwrap();
        assert_eq!(read_env_file(&env).unwrap(), "A=1\n");
    }

    #[test]
    fn resolve_image_prefers_override_and_falls_back_to_env() {
        assert_eq!(resolve_image(Some("img:1"), None).unwrap(), "img:1");
        let env = "WARP_SPC=registry.example/cloud\nWPARSE_TAG=0.41.0-alpha\n";
        assert_eq!(
            resolve_image(Some(""), Some(env)).unwrap(),
            "registry.example/cloud/warp-parse:0.41.0-alpha"
        );
        assert!(
            resolve_image(None, Some("WARP_SPC=only\n"))
                .unwrap_err()
                .contains("WARP_SPC")
        );
        assert!(
            resolve_image(None, None)
                .unwrap_err()
                .contains("WPARSE_TAG")
        );
    }

    #[test]
    fn endpoints_default_and_override() {
        let defaults = Endpoints::resolve(None, None);
        assert_eq!(defaults.vm, "http://victoria-metrics:8428");
        assert_eq!(defaults.gateway, "http://gateway:3001");

        let empty = Endpoints::resolve(Some(String::new()), Some(String::new()));
        assert_eq!(empty.vm, "http://victoria-metrics:8428");

        let custom = Endpoints::resolve(Some("http://vm:1".into()), Some("http://gw:2".into()));
        assert_eq!(custom.vm, "http://vm:1");
        assert_eq!(custom.gateway, "http://gw:2");
    }

    #[test]
    fn docker_args_preserve_order_and_endpoints() {
        let endpoints = Endpoints::resolve(Some("http://vm:1".into()), Some("http://gw:2".into()));
        let env_file = PathBuf::from("/stack/.env");
        let host = PathBuf::from("/stack/sys/data-plane");
        let request = CheckRequest {
            env_file: Some(&env_file),
            endpoints: &endpoints,
            host_dir: &host,
            container_dir: "/check",
            image: "example.test/warp-parse:fake",
        };
        let args: Vec<String> = run_check_args(&request)
            .into_iter()
            .map(|arg| arg.to_string_lossy().into_owned())
            .collect();
        assert_eq!(
            args,
            vec![
                "run",
                "--rm",
                "--network",
                "none",
                "--entrypoint",
                "wparse",
                "--env-file",
                "/stack/.env",
                "-e",
                "WPARSE_VM_ENDPOINT=http://vm:1",
                "-e",
                "WPARSE_GATEWAY_ENDPOINT=http://gw:2",
                "-v",
                "/stack/sys/data-plane:/check:ro",
                "example.test/warp-parse:fake",
                "check",
                "--work-root",
                "/check",
            ]
        );

        let no_env = CheckRequest {
            env_file: None,
            ..request
        };
        let args: Vec<String> = run_check_args(&no_env)
            .into_iter()
            .map(|arg| arg.to_string_lossy().into_owned())
            .collect();
        assert!(!args.iter().any(|arg| arg == "--env-file"));

        // 宿主路径含空格时必须仍是一个参数（shell 版本靠引号，Rust 构造 OsString 更直接）。
        let spaced = PathBuf::from("/stack with space/sys/data-plane");
        let spaced_request = CheckRequest {
            env_file: None,
            endpoints: &endpoints,
            host_dir: &spaced,
            container_dir: "/check",
            image: "img:1",
        };
        let args: Vec<String> = run_check_args(&spaced_request)
            .into_iter()
            .map(|arg| arg.to_string_lossy().into_owned())
            .collect();
        assert!(args.contains(&"/stack with space/sys/data-plane:/check:ro".to_string()));
    }

    #[test]
    fn old_image_skips_without_running_checks() {
        let temp = TempRoot::new("old-image");
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: false,
            ..FakeDocker::default()
        };
        let (code, out, _err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 0);
        assert!(out.contains("skip:"));
        assert!(docker.calls().iter().any(|call| call.starts_with("probe ")));
        assert!(!docker.calls().iter().any(|call| call.starts_with("check ")));
    }

    #[test]
    fn check_failure_exit_1_reports_semantic_issue() {
        let temp = TempRoot::new("semantic");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![1]),
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("语义问题"));
        assert!(err.contains("种子与工作根都要改"));
        assert!(
            docker
                .calls()
                .iter()
                .any(|call| call.contains("mount=/check"))
        );
        assert!(
            !docker
                .calls()
                .iter()
                .any(|call| call.contains("mount=/work"))
        );
    }

    #[test]
    fn check_failure_exit_2_reports_config_load_failure() {
        let temp = TempRoot::new("load-fail");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![2]),
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("配置加载失败"));
        assert!(!err.contains("两个 sink 分组绑定"));
    }

    #[test]
    fn unexpected_check_exit_code_is_reported_verbatim() {
        let temp = TempRoot::new("unexpected-rc");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![7]),
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("check 退出码 7"));
        assert!(!err.contains("语义问题"));
        assert!(!err.contains("配置加载失败"));
    }

    #[test]
    fn docker_spawn_error_is_actionable() {
        let temp = TempRoot::new("spawn-error");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_error: Some("模拟 docker 启动失败".to_string()),
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("无法执行"));
        assert!(err.contains("模拟 docker 启动失败"));
        assert!(err.contains("处置"));
    }

    #[test]
    fn check_ok_runs_seed_and_ready_work_with_endpoints() {
        let temp = TempRoot::new("ok");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![0, 0]),
            ..FakeDocker::default()
        };
        let endpoints = Endpoints::resolve(Some("http://vm:9".into()), Some("http://gw:8".into()));
        let (code, out, err) = run(&docker, &options, &endpoints);
        assert_eq!(code, 0, "{err}");
        assert!(out.contains("数据面配置检查通过"));
        let calls = docker.calls();
        let checks: Vec<_> = calls
            .iter()
            .filter(|call| call.starts_with("check "))
            .collect();
        assert_eq!(checks.len(), 2, "{calls:#?}");
        assert!(checks[0].contains("mount=/check"));
        assert!(checks[0].contains("vm=http://vm:9"));
        assert!(checks[0].contains("gateway=http://gw:8"));
        assert!(checks[1].contains("mount=/work"));
    }

    #[test]
    fn empty_work_root_skips_work_check() {
        let temp = TempRoot::new("empty-work");
        let work = temp.path().join("data-plane-run/work");
        fs::create_dir_all(work.join("identity")).unwrap();
        fs::create_dir_all(work.join("data")).unwrap();
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![0]),
            ..FakeDocker::default()
        };
        let (code, out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 0, "{err}");
        assert!(out.contains("尚未初始化"));
        let checks: Vec<_> = docker
            .calls()
            .into_iter()
            .filter(|call| call.starts_with("check "))
            .collect();
        assert_eq!(checks.len(), 1);
        assert!(checks[0].contains("mount=/check"));
    }

    #[test]
    fn partial_work_root_fails_before_running_checks() {
        let temp = TempRoot::new("partial-work");
        let work = temp.path().join("data-plane-run/work");
        fs::create_dir_all(work.join("conf")).unwrap();
        fs::create_dir_all(work.join("connectors")).unwrap();
        fs::write(work.join("conf/wparse.toml"), "x").unwrap();
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("半初始化"));
        assert!(err.contains("models/"));
        assert!(err.contains("topology/"));
        assert!(!docker.calls().iter().any(|call| call.starts_with("check ")));
        // 本地状态错误应该在 Docker 探测之前就拦住（不依赖 docker 是否可用）。
        assert!(docker.calls().is_empty(), "{:?}", docker.calls());
    }

    #[test]
    fn partial_work_root_fails_even_when_docker_unavailable() {
        let temp = TempRoot::new("partial-no-docker");
        let work = temp.path().join("data-plane-run/work");
        fs::create_dir_all(work.join("conf")).unwrap();
        fs::write(work.join("conf/wparse.toml"), "x").unwrap();
        let options = options_for(temp.path());
        let docker = FakeDocker::default();
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("半初始化"));
        assert!(docker.calls().is_empty(), "{:?}", docker.calls());
    }

    #[test]
    fn missing_seed_fails_without_starting_a_container() {
        let temp = TempRoot::new("missing-seed");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        fs::remove_dir_all(&options.seed).unwrap();
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("种子目录不完整"));
        assert!(err.contains("目录不存在"));
        assert!(!docker.calls().iter().any(|call| call.starts_with("check ")));
    }

    #[test]
    fn missing_seed_fails_even_when_docker_unavailable() {
        let temp = TempRoot::new("missing-seed-no-docker");
        let options = options_for(temp.path());
        fs::remove_dir_all(&options.seed).unwrap();
        let docker = FakeDocker::default();
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("种子目录不完整"));
        assert!(docker.calls().is_empty(), "{:?}", docker.calls());
    }

    #[test]
    fn partial_seed_fails_without_starting_a_container() {
        let temp = TempRoot::new("partial-seed");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        fs::remove_dir_all(options.seed.join("models")).unwrap();
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("种子目录不完整"));
        assert!(err.contains("models/"));
        assert!(!docker.calls().iter().any(|call| call.starts_with("check ")));
    }

    #[test]
    fn work_root_not_dir_is_rejected() {
        let temp = TempRoot::new("not-dir");
        let work = temp.path().join("data-plane-run/work");
        fs::create_dir_all(work.parent().unwrap()).unwrap();
        fs::write(&work, "x").unwrap();
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("不是目录"));
    }

    #[test]
    fn docker_unavailable_skips() {
        let temp = TempRoot::new("no-docker");
        let options = options_for(temp.path());
        let docker = FakeDocker::default();
        let (code, out, _err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 0);
        assert!(out.contains("skip:"));
        assert_eq!(docker.calls(), vec!["info".to_string()]);
    }

    #[test]
    fn pull_failure_exits_1() {
        let temp = TempRoot::new("pull-fail");
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: false,
            pull_ok: false,
            supports_check: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("拉不下来"));
        assert!(docker.calls().iter().any(|call| call.starts_with("pull ")));
    }

    #[test]
    fn pull_ok_continues() {
        let temp = TempRoot::new("pull-ok");
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = options_for(temp.path());
        let docker = FakeDocker {
            available: true,
            image_exists: false,
            pull_ok: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![0, 0]),
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 0, "{err}");
        assert!(docker.calls().iter().any(|call| call.starts_with("pull ")));
    }

    #[test]
    fn image_resolves_from_env_when_not_given() {
        let temp = TempRoot::new("env-image");
        fs::write(
            temp.path().join(".env"),
            "WARP_SPC=registry.example/cloud\nWPARSE_TAG=0.41.0-alpha\n",
        )
        .unwrap();
        ready_work(&temp.path().join("data-plane-run/work"));
        let options = Options {
            root: temp.path().to_path_buf(),
            image: None,
            seed: temp.path().join("sys/data-plane"),
            work: temp.path().join("data-plane-run/work"),
        };
        ready_work(&options.seed);
        let docker = FakeDocker {
            available: true,
            image_exists: true,
            supports_check: true,
            check_rcs: RefCell::new(vec![0, 0]),
            ..FakeDocker::default()
        };
        let (code, out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 0, "{err}");
        assert!(out.contains("registry.example/cloud/warp-parse:0.41.0-alpha"));
        assert!(
            docker
                .calls()
                .iter()
                .any(|call| call == "image inspect registry.example/cloud/warp-parse:0.41.0-alpha")
        );
    }

    #[test]
    fn missing_image_env_exits_1() {
        let temp = TempRoot::new("missing-env");
        let options = Options {
            root: temp.path().to_path_buf(),
            image: None,
            seed: temp.path().join("sys/data-plane"),
            work: temp.path().join("data-plane-run/work"),
        };
        ready_work(&options.seed);
        let docker = FakeDocker {
            available: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains("WARP_SPC"));
    }

    #[test]
    fn invalid_utf8_env_file_is_reported_with_context() {
        let temp = TempRoot::new("bad-env");
        let mut options = options_for(temp.path());
        options.image = None;
        fs::write(options.root.join(".env"), [0xff, 0xfe, 0x00]).unwrap();
        let docker = FakeDocker {
            available: true,
            ..FakeDocker::default()
        };
        let (code, _out, err) = run(&docker, &options, &default_endpoints());
        assert_eq!(code, 1);
        assert!(err.contains(".env"), "{err}");
        assert!(err.contains("读取"), "{err}");
        assert!(!err.contains("WARP_SPC"), "{err}");
    }

    #[test]
    fn parse_args_handles_help_version_and_unknown() {
        assert!(matches!(
            parse_args(vec!["--help".into()].into_iter()).unwrap(),
            ParseOutcome::Help
        ));
        assert!(matches!(
            parse_args(vec!["--version".into()].into_iter()).unwrap(),
            ParseOutcome::Version
        ));
        assert!(parse_args(vec!["--bogus".to_string()].into_iter()).is_err());
        for flag in ["--root", "--image", "--seed", "--work"] {
            assert!(parse_args(vec![flag.to_string()].into_iter()).is_err());
        }

        let Ok(ParseOutcome::Run(defaults)) =
            parse_args(vec!["--root", "/tmp/stack"].into_iter().map(String::from))
        else {
            panic!("expected Run");
        };
        assert_eq!(defaults.seed, PathBuf::from("/tmp/stack/sys/data-plane"));
        assert_eq!(
            defaults.work,
            PathBuf::from("/tmp/stack/data-plane-run/work")
        );
        assert_eq!(defaults.image, None);

        let Ok(ParseOutcome::Run(options)) = parse_args(
            vec![
                "--root",
                "/tmp/stack",
                "--image",
                "img:1",
                "--seed",
                "/s",
                "--work",
                "/w",
            ]
            .into_iter()
            .map(String::from),
        ) else {
            panic!("expected Run");
        };
        assert_eq!(options.root, PathBuf::from("/tmp/stack"));
        assert_eq!(options.image.as_deref(), Some("img:1"));
        assert_eq!(options.seed, PathBuf::from("/s"));
        assert_eq!(options.work, PathBuf::from("/w"));
    }

    #[test]
    fn check_help_args_order() {
        let image = "example.test/warp-parse:fake";
        let args: Vec<String> = check_help_args(None, image)
            .into_iter()
            .map(|arg| arg.to_string_lossy().into_owned())
            .collect();
        assert_eq!(
            args,
            vec![
                "run",
                "--rm",
                "--network",
                "none",
                "--entrypoint",
                "wparse",
                image,
                "check",
                "--help",
            ]
        );

        let env_file = PathBuf::from("/stack/.env");
        let args: Vec<String> = check_help_args(Some(&env_file), image)
            .into_iter()
            .map(|arg| arg.to_string_lossy().into_owned())
            .collect();
        let env_pos = args.iter().position(|arg| arg == "--env-file").unwrap();
        assert_eq!(args[env_pos + 1], "/stack/.env");
        assert_eq!(args[env_pos + 2], image);
    }
}

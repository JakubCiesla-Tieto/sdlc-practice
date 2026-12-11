---
name: scaffold-stack
description: Add the first application skeleton ("hello" code, test, build manifest) for the technology stack configured in .sdlc/config.yml, from a fixed recipe per stack (node, python, java, go, dotnet, rust, cpp, swift). Use this when asked to scaffold, bootstrap or set up the first code of the project.
---
# Scaffold the stack

Add the minimal "hello" skeleton for the stack in `.sdlc/config.yml → stack.language`, using **exactly**
the recipe below so that every project of the same stack looks identical. Project name: from
`.sdlc/config.yml → project.name` (use a kebab-case `<app>` / PascalCase `<App>` derived from it).

General rules
- Build manifests at the repository root; production code only under `src/`; tests only under `tests/`.
- Leave `.sdlc/config.yml → commands` empty when the defaults below already work (check with `.sdlc/bin/sdlc doctor`).
- Finish with `sdlc setup && sdlc lint && sdlc test && sdlc build` passing; build output goes to `dist/`
  (`commands.artifact_path`). Open a PR `chore(scaffold): <stack> skeleton` (no work item needed).

## node — TypeScript
- `package.json` (`"type": "module"`, scripts `lint: eslint .`, `test: vitest run`, `build: tsc -p tsconfig.json`),
  devDependencies `typescript`, `vitest`, `eslint`, `typescript-eslint`, `@types/node`; commit `package-lock.json`.
- `tsconfig.json` (`rootDir: src`, `outDir: dist`, `strict: true`, `module/moduleResolution: NodeNext`).
- `eslint.config.js` (typescript-eslint recommended), `vitest.config.ts` (`include: ["tests/**/*.test.ts"]`).
- `src/index.ts` exporting `hello(name: string): string`; `tests/unit/index.test.ts`.

## python — src layout
- `pyproject.toml` (build backend hatchling, `[project.optional-dependencies] dev = ["pytest", "ruff", "build"]`,
  `[tool.pytest.ini_options] testpaths = ["tests"]`, `[tool.ruff] src = ["src"]`).
- `src/<app_package>/__init__.py` with `def hello(name: str) -> str`; `tests/unit/test_hello.py`.

## java — Maven (Gradle only if `stack.build_tool: gradle`)
- `pom.xml` with `<sourceDirectory>src/main/java</sourceDirectory>`, `<testSourceDirectory>tests/java</testSourceDirectory>`,
  resources `src/main/resources`, JUnit 5 + Surefire, Java version = `stack.version` (default 21). Add the Maven wrapper (`mvnw`, `.mvn/`).
- `src/main/java/<group path>/<App>.java`; `tests/java/<group path>/<App>Test.java`.
- Gradle variant: `build.gradle.kts` + `settings.gradle.kts` + wrapper, `sourceSets { main { java.srcDirs("src/main/java") } test { java.srcDirs("tests/java") } }`.

## go
- `go.mod` at the root (`module github.com/<owner>/<repo>`), `src/cmd/<app>/main.go`, `src/internal/<app>/hello.go`.
- Go requires unit tests next to the code: `src/internal/<app>/hello_test.go`. Cross-package integration tests go in `tests/integration/`.

## dotnet
- `<App>.sln` at the root; `src/<App>/<App>.csproj`; `tests/<App>.Tests/<App>.Tests.csproj` (xUnit) referencing the app project.
- `global.json` pinning `stack.version`; `Directory.Build.props` with `Nullable`, `TreatWarningsAsErrors`.

## rust
- `Cargo.toml` at the root (`[lib] path = "src/lib.rs"`, optional `[[bin]] path = "src/main.rs"`), `src/lib.rs` with `pub fn hello`.
- Integration tests in `tests/hello.rs` (Cargo's native `tests/` directory).

## cpp — C++ with CMake (plain C: the same layout with `LANGUAGES C` and CTest executables instead of GoogleTest)
- `CMakeLists.txt` at the root: `cmake_minimum_required(VERSION 3.24)`, `project(<app> VERSION 0.1.0 LANGUAGES CXX)`,
  C++20 (`CMAKE_CXX_STANDARD 20`, `CMAKE_CXX_STANDARD_REQUIRED ON`, `CMAKE_CXX_EXTENSIONS OFF`); an `INTERFACE`
  library `project_warnings` (`-Wall -Wextra -Wpedantic -Werror`, with MSVC `/W4 /WX`) that only the project's own
  targets link — third-party code must not inherit it; `add_subdirectory(src)`; `include(CTest)` and
  `if(BUILD_TESTING) add_subdirectory(tests) endif()`.
- `src/CMakeLists.txt`: library `<app>_lib` (`hello.cpp`, `target_include_directories(… PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})`),
  executable `<app>` (`main.cpp`, links the library), `install(TARGETS <app> RUNTIME DESTINATION bin)`.
- `src/hello.hpp` / `src/hello.cpp` with `std::string hello(const std::string &name)`; `src/main.cpp`.
- `tests/CMakeLists.txt`: GoogleTest through `FetchContent`, pinned to a release tag (`GIT_TAG v1.18.0`,
  `FIND_PACKAGE_ARGS NAMES GTest`), `set(INSTALL_GTEST OFF CACHE BOOL "" FORCE)`; executable `unit_tests` from
  `tests/unit/hello_test.cpp` linked to `<app>_lib`, `project_warnings` and `GTest::gtest_main`;
  `include(GoogleTest)` + `gtest_discover_tests(unit_tests)`.
- `.clang-format` (`BasedOnStyle: LLVM`, `ColumnLimit: 100`). Dependencies, if any, in a `vcpkg.json` manifest
  (then run `.sdlc/scripts/render-stack.sh` so that Dependabot watches it).
- Defaults: setup `cmake -S . -B build -DCMAKE_BUILD_TYPE=Release` · lint `clang-format --dry-run --Werror` over
  `src/` and `tests/` · test `cmake --build build` + `ctest --test-dir build` · build `cmake --install build --prefix dist`.

## swift — Swift Package Manager
- `Package.swift` at the root (`// swift-tools-version: 6.0`): library target `<App>` (`path: "src/<App>"`), executable
  target `<App>CLI` (`path: "src/<App>CLI"`, depends on the library, product `.executable(name: "<app>", targets: ["<App>CLI"])`
  — omit it for a pure library), test target `<App>Tests` (`path: "tests/<App>Tests"`, depends on the library).
- `src/<App>/Hello.swift` with `public func hello(_ name: String) -> String`; `src/<App>CLI/main.swift`;
  `tests/<App>Tests/HelloTests.swift` with Swift Testing (`import Testing`, `@Test`, `#expect`).
- `.swift-format` (`{ "version": 1, "lineLength": 120, "indentation": { "spaces": 2 } }`). Commit `Package.resolved`
  as soon as the package has dependencies.
- Defaults: setup `swift package resolve` · lint `swift format lint --strict --recursive Package.swift src tests` ·
  test `swift test` · build `swift build -c release`, executables copied to `dist/`.
- Apple-platform app built with Xcode: keep the `.xcodeproj` at the root, sources under `src/`, tests under `tests/`,
  set `stack.runner: macos-latest` and the `commands.*` to `xcodebuild …` (examples in `docs/sdlc/configuration.md`).
  There is no generated skeleton for it — create the project in Xcode.

## generic
- No skeleton. Set `commands.lint/test/build` in `.sdlc/config.yml` to the project's own tools and keep code in `src/`.

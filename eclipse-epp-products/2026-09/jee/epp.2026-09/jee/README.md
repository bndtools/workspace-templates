# Eclipse IDE for Enterprise Java and Web Developers (epp.2026-09)

Launches the **Eclipse IDE for Enterprise Java and Web Developers** of [EPP 2026-09](https://www.eclipse.org/downloads/packages/release/2026-09/r)
(product `org.eclipse.epp.package.jee.product`, application `org.eclipse.ui.ide.workbench`) with bnd, without an Eclipse installation.
The launch recreates the installed package `eclipse-jee-2026-09-R`: same bundles, start levels, `eclipse.ini`
and `config.ini`. bnd's launcher and
[`org.bndtools.applaunch`](https://github.com/bndtools/bnd/tree/master/org.bndtools.applaunch) take the place of
the Equinox launcher.

See the [repository README](../../README.md) for the overall layout and the other products.

## Files

| File | Purpose |
|---|---|
| [`jee.common.bndrun`](jee.common.bndrun) | root features, `eclipse.ini` (`-runvm`, `-runprogramargs`) and `config.ini` (`-runproperties`) of the installed package; platform independent, not launchable |
| [`jee.win32.bndrun`](jee.win32.bndrun) | launch file for Windows x86_64: includes the common file and [`platform.win32.x86_64.bndrun`](../shared/platform.win32.x86_64.bndrun), carries the resolved `-runbundles` (988 bundles with `org.bndtools.applaunch`) |
| [`jee.linux.bndrun`](jee.linux.bndrun) | launch file for Linux x86_64 (gtk): includes the common file and [`platform.linux.x86_64.bndrun`](../shared/platform.linux.x86_64.bndrun), carries the resolved `-runbundles` (984 bundles with `org.bndtools.applaunch`) |
| [`jee.macosx.bndrun`](jee.macosx.bndrun) | launch file for macOS aarch64 (cocoa): includes the common file and [`platform.macosx.aarch64.bndrun`](../shared/platform.macosx.aarch64.bndrun), carries the resolved `-runbundles` (986 bundles with `org.bndtools.applaunch`) |
| `generated/` | created at launch time: launch properties, install area (`osgi.install.area`), configuration area `configuration-<os>`, p2 data area; ignored by git |
| `workspace/` | the IDE workspace of the launches (`osgi.instance.area`); ignored by git |

## Design

### Include structure

```mermaid
flowchart TD
    W["jee.win32.bndrun<br/>-runbundles (resolved)"] --> C
    L["jee.linux.bndrun<br/>-runbundles (resolved)"] --> C
    M["jee.macosx.bndrun<br/>-runbundles (resolved)"] --> C
    W --> PW["shared/platform.win32.x86_64.bndrun<br/>osgi.os/ws/arch, platform.* macros"]
    L --> PL["shared/platform.linux.x86_64.bndrun"]
    M --> PM["shared/platform.macosx.aarch64.bndrun<br/>-XstartOnFirstThread"]
    C["jee.common.bndrun<br/>features, eclipse.ini (-runvm, -runprogramargs),<br/>config.ini (-runproperties), -runstorage"] -->|"-include: ~ (keeps own values)"| S
    S["shared/eclipse.shared.bndrun<br/>-standalone repositories, -runfw, -runee, common features,<br/>applaunch, start levels, extra bundles, EclipseStarter defaults"] --> X[("shared/index/*.xml.gz<br/>SimRel + EPP 2026-09")]
    S --> A[("Maven Central<br/>org.bndtools:org.bndtools.applaunch:7.5.0")]
    X -.->|"download on demand"| K[("../.cache")]
```

`-include` normally lets the included file overwrite the properties of the including file. The
[`~` prefix](https://bnd.bndtools.org/instructions/include.html#explanation-of--include-instruction) turns
this around, so the values of `jee.common.bndrun` win over the ones of `eclipse.shared.bndrun`. The launch
files use a plain `-include`; the platform file only adds `.platform` keys, which bnd merges with the others.

### Startup

```mermaid
sequenceDiagram
    autonumber
    participant U as bnd run
    participant L as launcher JVM (aQute.launcher)
    participant F as Equinox (-runfw)
    participant A as org.bndtools.applaunch (level 1)
    participant E as org.eclipse.equinox.app
    participant W as Workbench
    U->>L: java -runvm ... EmbeddedLauncher -runprogramargs
    L->>F: create framework (-runproperties, storage generated/configuration-{os})
    L->>F: install -runbundles, set start levels
    L->>F: raise start level 1 to 7
    F->>A: start (level 1)
    F->>F: level 2 simpleconfigurator, level 3 scr/common/event/spifly/logback/slf4j.simple, level 5 the rest
    L-->>A: launcher service ready (launcher.arguments)
    A->>A: parse args like the Equinox launcher (-os, -product, -vmargs ...)
    A->>E: start, register ApplicationLauncher
    E->>A: launch(application = eclipse.application / -product)
    A->>L: register Runnable main.thread=true
    L->>W: run on the JVM main thread
    W-->>U: workspace dialog, then the IDE, bnd run returns when the IDE exits
```

### Bundle resolution

```mermaid
flowchart LR
    F["root features<br/>jee.common.bndrun +<br/>common features"] --> R["bnd resolver<br/>osgi.os/ws/arch of the platform,<br/>eclipse.platform of all platforms<br/>(resolver only), JavaSE-25"]
    R --> D["-runbundles+ decorator<br/>(start levels, platform filter)"]
    R --> X["-runrequires.installation<br/>bundles p2 adds via p2.inf or optional<br/>requirements (pde.runtime, cdt.core.{os},<br/>nebula, egit, rcp)"]
    X --> D
    D --> O["-runbundles in<br/>jee.{os}.bndrun"]
```

The root features are required as `bnd.identity;id=<feature>;type=org.eclipse.update.feature` (macro
`${feature;<id>}`); the resolver expands them into their plugins and included features for the platform of
the launch file.

### Equinox launcher versus bnd

The installed package (`eclipse-jee-2026-09-R`) and this folder start the same bundles with the same start
levels and arguments; only the launcher differs.

| Installed package | bnd launch |
|---|---|
| `eclipse.exe` / `eclipse` (native launcher), `org.eclipse.equinox.launcher` | `bnd run` with `biz.aQute.launcher` |
| `eclipse.ini` VM arguments | `-runvm` in `jee.common.bndrun` |
| `eclipse.ini` program arguments, handled by `EclipseStarter` | `-runprogramargs`, handled by `org.bndtools.applaunch` |
| `-vm` / bundled JRE `org.eclipse.justj.*` | the JVM of `JAVA_HOME` (Java 25) |
| `configuration/config.ini` | `-runproperties` in `jee.common.bndrun` |
| `org.eclipse.equinox.simpleconfigurator` + `bundles.info` | `-runbundles` with `startlevel` attributes |
| `configuration/` | `generated/configuration-<os>` (`-runstorage`, kept with `-runkeep`) |
| `eclipse/` (`osgi.install.area`) | `generated/` |
| `EclipseStarter` defaults (`osgi.compatibility.bootdelegation`) | `-runproperties.installation` in `eclipse.shared.bndrun` |
| p2 profile, `p2/` | none; the bundles come from the OSGi indexes in `../shared/index` |

### eclipse.ini and config.ini

Taken from the p2 metadata of the EPP repository (`toolingepp.package.jee.ini|config.<ws>.<os>.<arch>`) and the
touchpoints of the installed units that add VM arguments:

| Source | VM arguments |
|---|---|
| `org.eclipse.jdt.core` | `-XX:CompileCommand=quiet`, `-XX:CompileCommand=exclude org.eclipse.jdt.internal.core.dom.rewrite.ASTRewriteAnalyzer::getExtendedRange` (`vmargs.common`) |
| `org.eclipse.epp.package.common.feature` | `-Dorg.eclipse.ecf.provider.filetransfer.excludeContributors=org.eclipse.ecf.provider.filetransfer.httpclientjava` (`vmargs.common`) |
| `toolingepp.package.jee.ini.*` | `-Dosgi.requiredJavaVersion=25`, `-Dosgi.instance.area.default=@user.home/eclipse-workspace`, `-Dosgi.dataAreaRequiresExplicitInit=true`, `-Dorg.eclipse.swt.graphics.Resource.reportNonDisposed=true`, `-Declipse.e4.inject.javax.warning=false`, `-Dsun.java.command=Eclipse`, `-Declipse.platform.mergeTrust=true`, `-XX:+UseG1GC`, `-XX:+UseStringDeduplication`, `--add-modules=ALL-SYSTEM` |

`config.ini` contributes `eclipse.application`, `eclipse.buildId`,
`eclipse.product`, `osgi.bundles.defaultStartLevel`. The workspace is not chosen in a dialog:
`osgi.instance.area=${.}/workspace` in `-runproperties` sets it to `jee/workspace`, as `-data` would, so every
product has its own workspace next to its launch files, ignored by git.

* `org.eclipse.jpt.jpa.feature` is left out: Dali JPA tools: the feature.xml imports org.eclipse.datatools.*.feature version 2, SimRel only has 1.15.x. p2 tolerates this, bnd treats it as mandatory.
* `org.eclipse.jpt.jpa.eclipselink.feature` is left out: see org.eclipse.jpt.jpa.feature.

### Start levels

`bundles.info` level + 1, so that level 1 is free for `org.bndtools.applaunch`: it must see the program
arguments before `org.eclipse.core.runtime` starts the application container.

| Level | Bundles | `bundles.info` |
|---:|---|---:|
| 1 | `org.bndtools.applaunch` | - |
| 2 | `org.eclipse.equinox.simpleconfigurator` | 1 |
| 3 | `org.apache.aries.spifly.dynamic.bundle`, `org.apache.felix.scr`, `org.eclipse.equinox.common`, `org.eclipse.equinox.event`, `ch.qos.logback.classic` and `slf4j.simple` when present | 2 |
| 5 | all other bundles (`launch.startlevel.default`) | 4 |
| 7 | framework start level (`org.osgi.framework.startlevel.beginning`) | 6 (`osgi.startLevel`) |

The start levels are attached by the `-runbundles+` decorator of
[`eclipse.shared.bndrun`](../shared/eclipse.shared.bndrun), which also removes the
`org.eclipse.cdt.core` and SWT fragments of other platforms; a resolve writes them into `-runbundles`.
The resolver sees all platforms (`-runprovidedcapabilities`) because some features require the fragments
of every platform; Equinox only sees the platform of the launch file.

### Bundles p2 adds outside the feature model

| Bundle | Why p2 installs it |
|---|---|
| `org.eclipse.pde.runtime` | optional, greedy requirement in the `p2.inf` of `org.eclipse.epp.package.common.feature` |
| `org.eclipse.cdt.core.<os>` | requirement in the `p2.inf` of the terminal connectors |
| `org.eclipse.nebula.widgets.cdatetime`, `org.eclipse.nebula.cwt` | optional `Require-Bundle` of `org.eclipse.emf.edit.ui` |
| `org.eclipse.egit`, `org.eclipse.rcp` | branding bundles with the id of their feature |

The bundle list was not compared with an installation of `eclipse-jee-2026-09-R`; for `java` 2026-09 the same
rules gave exactly the bundles and versions of its `bundles.info`.

### Root features

The 82 product features of `jee.common.bndrun`, plus the 10 common features of
[`eclipse.shared.bndrun`](../shared/eclipse.shared.bndrun):

* `org.eclipse.buildship`
* `org.eclipse.datatools.common.doc.user`
* `org.eclipse.datatools.connectivity.doc.user`
* `org.eclipse.datatools.connectivity.feature`
* `org.eclipse.datatools.connectivity.oda.designer.core.feature`
* `org.eclipse.datatools.connectivity.oda.designer.feature`
* `org.eclipse.datatools.connectivity.oda.feature`
* `org.eclipse.datatools.doc.user`
* `org.eclipse.datatools.enablement.apache.derby.feature`
* `org.eclipse.datatools.enablement.feature`
* `org.eclipse.datatools.enablement.hsqldb.feature`
* `org.eclipse.datatools.enablement.ibm.feature`
* `org.eclipse.datatools.enablement.ingres.feature`
* `org.eclipse.datatools.enablement.jdbc.feature`
* `org.eclipse.datatools.enablement.jdt.feature`
* `org.eclipse.datatools.enablement.msft.feature`
* `org.eclipse.datatools.enablement.mysql.feature`
* `org.eclipse.datatools.enablement.oda.designer.feature`
* `org.eclipse.datatools.enablement.oda.feature`
* `org.eclipse.datatools.enablement.oracle.feature`
* `org.eclipse.datatools.enablement.postgresql.feature`
* `org.eclipse.datatools.enablement.sap.feature`
* `org.eclipse.datatools.enablement.sdk.feature`
* `org.eclipse.datatools.enablement.sqlite.feature`
* `org.eclipse.datatools.enablement.sybase.feature`
* `org.eclipse.datatools.intro`
* `org.eclipse.datatools.modelbase.feature`
* `org.eclipse.datatools.sdk.feature`
* `org.eclipse.datatools.sqldevtools.data.feature`
* `org.eclipse.datatools.sqldevtools.ddl.feature`
* `org.eclipse.datatools.sqldevtools.ddlgen.feature`
* `org.eclipse.datatools.sqldevtools.feature`
* `org.eclipse.datatools.sqldevtools.parsers.feature`
* `org.eclipse.datatools.sqldevtools.results.feature`
* `org.eclipse.datatools.sqldevtools.schemaobjecteditor.feature`
* `org.eclipse.datatools.sqldevtools.sqlbuilder.feature`
* `org.eclipse.datatools.sqltools.doc.user`
* `org.eclipse.eclemma.feature`
* `org.eclipse.epp.package.jee.feature`
* `org.eclipse.jdt`
* `org.eclipse.jdt.bcoview.feature`
* `org.eclipse.jpt.common.eclipselink.feature`
* `org.eclipse.jpt.common.feature`
* `org.eclipse.jpt.jaxb.eclipselink.feature`
* `org.eclipse.jpt.jaxb.feature`
* `org.eclipse.jsf.feature`
* `org.eclipse.jst.common.fproj.enablement.jdt`
* `org.eclipse.jst.enterprise_ui.feature`
* `org.eclipse.jst.jsf.apache.trinidad.tagsupport.feature`
* `org.eclipse.jst.server_adapters.ext.feature`
* `org.eclipse.jst.server_adapters.feature`
* `org.eclipse.jst.server_ui.feature`
* `org.eclipse.jst.web_ui.feature`
* `org.eclipse.jst.webpageeditor.feature`
* `org.eclipse.jst.ws.axis2tools.feature`
* `org.eclipse.jst.ws.cxf.feature`
* `org.eclipse.jst.ws.jaxws.dom.feature`
* `org.eclipse.jst.ws.jaxws.feature`
* `org.eclipse.m2e.feature`
* `org.eclipse.m2e.lemminx.feature`
* `org.eclipse.m2e.logback.feature`
* `org.eclipse.m2e.pde.feature`
* `org.eclipse.m2e.wtp.feature`
* `org.eclipse.m2e.wtp.jaxrs.feature`
* `org.eclipse.m2e.wtp.jpa.feature`
* `org.eclipse.m2e.wtp.jsf.feature`
* `org.eclipse.mylyn.commons.activity.feature`
* `org.eclipse.mylyn.egit.feature`
* `org.eclipse.mylyn.git.feature`
* `org.eclipse.mylyn.github.feature`
* `org.eclipse.mylyn.ide.feature`
* `org.eclipse.mylyn.jdt.feature`
* `org.eclipse.mylyn.jenkins.feature`
* `org.eclipse.mylyn.pde.feature`
* `org.eclipse.mylyn.reviews.feature`
* `org.eclipse.pde`
* `org.eclipse.tips.feature`
* `org.eclipse.wildwebdeveloper.embedder.node.feature`
* `org.eclipse.wildwebdeveloper.feature`
* `org.eclipse.wst.common.fproj`
* `org.eclipse.wst.server_adapters.feature`
* `org.eclipse.wst.xsl.feature`

## Use

### Prerequisites

* **Java 25** (`-runee: JavaSE-25`, `-Dosgi.requiredJavaVersion=25`), e.g. Temurin 25. bnd runs the IDE on
  the JVM of `JAVA_HOME` (or `java` on the `PATH`).
* **bnd 7.6.0-SNAPSHOT** or newer: Eclipse feature support in `-runrequires` is not in 7.3.0.
  ```bash
  curl -fsSL -o ~/biz.aQute.bnd.jar https://bndtools.jfrog.io/artifactory/libs-snapshot-local/biz/aQute/bnd/biz.aQute.bnd/7.6.0-SNAPSHOT/biz.aQute.bnd-7.6.0-SNAPSHOT.jar
  ```
* **bash**: Git Bash on Windows. [`bnd.sh`](../../bnd.sh) lifts the JDK XML entity limits that the indexes exceed.
* **Network** to `download.eclipse.org` and `repo1.maven.org` for the first launch; the bundles are cached
  in `epp.2026-09/.cache`, `org.bndtools.applaunch` in `~/.m2/repository`.

### Launch

Run bnd from the release folder and pass the launch file with its folder; started inside `jee/` bnd silently
does nothing.

```bash
export JAVA_HOME=/path/to/jdk-25
export BND_JAR=~/biz.aQute.bnd.jar
cd epp.2026-09
bash ../bnd.sh run jee/jee.win32.bndrun     # Windows (Git Bash)
bash ../bnd.sh run jee/jee.linux.bndrun     # Linux, WSL
bash ../bnd.sh run jee/jee.macosx.bndrun    # macOS on Apple silicon
```

The IDE opens the workspace `jee/workspace` (created on the first start, ignored by git) without a dialog.
For another workspace change `osgi.instance.area` in `jee.common.bndrun`; `-data` in `-runprogramargs` has no
effect, because applaunch only sets locations that are still unset. `bnd run` stays in the foreground until the
IDE is closed. Program arguments of the Equinox launcher (e.g. `-clearPersistedState`, `-consoleLog`)
go into `-runprogramargs`; applaunch handles them like `eclipse.exe`.
`-clean` is the deletion of `generated/configuration-<os>`. Delete it also after a re-resolve:
bnd's launcher installs new bundles into the kept storage but does not uninstall the ones that are no
longer in `-runbundles`.

### Resolve and verify

```bash
cd epp.2026-09
bash ../bnd.sh resolve resolve -x jee/jee.linux.bndrun   # verify: stored -runbundles match the resolution
bash ../bnd.sh resolve resolve -W jee/jee.linux.bndrun   # re-resolve and write -runbundles back
cd .. && ./resolve.sh -r epp.2026-09 linux jee                 # resolve, report time and drift, restore the file
```

After a change of `-runrequires` or of the `-runbundles+` decorator, re-resolve all three launch files.
`resolve -W` appends changed entries at the end while `resolve -x` compares the order: if `-x` reports a
difference although the bundles are the same, empty `-runbundles` and write it again.

### Headless check

Starts the framework and all bundles without the workbench, as the CI does:

```bash
cd epp.2026-09
printf -- '-include: ${.}/jee.linux.bndrun\n-runproperties.probe: eclipse.ignoreApp=true,eclipse.consoleLog=true\n-runtrace: true\n' > jee/_probe.linux.bndrun
timeout 300 bash ../bnd.sh run jee/_probe.linux.bndrun > probe.log 2>&1; rm jee/_probe.linux.bndrun
grep -c BundleException probe.log      # expected: 0
```

With `-runtrace: true` the launcher prints a bundle table (`Id Levl State`); every bundle should be
`ACTIV`, `STRTD` (lazy) or `RSLVD` (fragment), none `INSTL`.

## Verified on Windows

Windows 11 x86_64, Temurin 25.0.3, bnd 7.6.0-SNAPSHOT: `jee.win32.bndrun` brought up the workbench window after 77 s with no error or warning entries in the workspace log; `resolve resolve -x` passes for win32, linux and macosx. macOS was not started.

## Use in WSL (Ubuntu, Debian)

The `linux` launch file runs in WSL 2. With WSLg (Windows 11, `wsl --version` shows a WSLg version) the IDE
window appears on the Windows desktop, titled `... - Eclipse IDE (Ubuntu)` or `(Debian)`.

```mermaid
flowchart LR
    subgraph Windows
      G["Git checkout<br/>C:/git/.../bnd-eclipse-epp-launch"]
      D["WSLg window"]
    end
    subgraph WSL["WSL 2 (Ubuntu 24.04 / Debian 13)"]
      J["Temurin 25<br/>~/.jdks/temurin-25"] --> B["bash ../bnd.sh run<br/>jee/jee.linux.bndrun"]
      B --> E["Eclipse (gtk, x86_64)"]
    end
    G -->|"/mnt/c/... or clone on ext4"| B
    E -->|"Wayland / X11"| D
```

### 1. Distribution

```powershell
wsl --install -d Ubuntu-24.04     # or: wsl --install -d Debian
wsl --update                      # brings WSLg
```

### 2. Packages

SWT needs GTK 3; the internal browser (welcome page, help) needs WebKitGTK.

| | Ubuntu 24.04 | Debian 13 (trixie) |
|---|---|---|
| Tools | `sudo apt install curl git` | `sudo apt install curl git ca-certificates` |
| GTK | `sudo apt install libgtk-3-0t64` | `sudo apt install libgtk-3-0t64 fonts-dejavu-core` |
| Browser (optional) | `sudo apt install libwebkit2gtk-4.1-0` | `sudo apt install libwebkit2gtk-4.1-0` |
| Headless (optional) | `sudo apt install xvfb` | `sudo apt install xvfb` |
| Java 25 | `sudo apt install openjdk-25-jdk` (noble-updates) or Temurin, see below | Temurin, see below: trixie only has an early access build of OpenJDK 25 |

Temurin 25 without root:

```bash
mkdir -p ~/.jdks/temurin-25
curl -fsSL https://api.adoptium.net/v3/binary/latest/25/ga/linux/x64/jdk/hotspot/normal/eclipse \
  | tar -xz -C ~/.jdks/temurin-25 --strip-components=1
~/.jdks/temurin-25/bin/java -version
```

### 3. bnd and checkout

```bash
curl -fsSL -o ~/biz.aQute.bnd.jar https://bndtools.jfrog.io/artifactory/libs-snapshot-local/biz/aQute/bnd/biz.aQute.bnd/7.6.0-SNAPSHOT/biz.aQute.bnd-7.6.0-SNAPSHOT.jar
git clone https://github.com/peterkir/bnd-eclipse-epp-launch.git ~/git/bnd-eclipse-epp-launch
```

Two places for the checkout:

* **ext4 (`~/git/...`)**, recommended: launches are several times faster than on `/mnt/c`
  (see [`doc/dev.md`](../../doc/dev.md)). The bundles are downloaded again into the `.cache` of this checkout.
* **The Windows checkout under `/mnt/c/...`**: no second download, the Windows launches and WSL share
  `epp.2026-09/.cache`. The framework storage is separate per platform (`generated/configuration-win32`,
  `generated/configuration-linux`), so both can be used alternately.

### 4. Launch

```bash
export JAVA_HOME=~/.jdks/temurin-25          # or /usr/lib/jvm/java-25-openjdk-amd64
export BND_JAR=~/biz.aQute.bnd.jar
cd ~/git/bnd-eclipse-epp-launch/epp.2026-09    # or /mnt/c/git/.../bnd-eclipse-epp-launch/epp.2026-09
bash ../bnd.sh run jee/jee.linux.bndrun
```

Without WSLg or in scripts use `xvfb-run -a bash ../bnd.sh run ...` or the headless check above.

### Proxy

bnd and Eclipse use `https_proxy`/`http_proxy` only partly. Behind a proxy that requires authentication
(HTTP `407`), downloads from WSL fail:

* Fill the bundle cache on Windows and launch from `/mnt/c`, or copy the cache. A Windows launch only downloads
  the Windows fragments; `bash ../bnd.sh resolve resolve -f jee/jee.linux.bndrun` on Windows also downloads
  the Linux ones (it prints errors for the features, which can be ignored). Then copy
  `epp.2026-09/.cache` into the ext4 checkout.
* Download the JDK and `biz.aQute.bnd.jar` on Windows and copy them, e.g. from `/mnt/c/Users/<user>/Downloads`;
  copy `org/bndtools/org.bndtools.applaunch/7.5.0` from the Windows `~/.m2/repository` as well.
* In the IDE set the proxy in *Preferences > General > Network Connections*; otherwise Buildship, m2e and
  the Marketplace log connection errors.

### Verified

On Windows 11 with WSL 2 and the Windows checkout under `/mnt/c`, Temurin 25.0.5.1 in `~/.jdks`, bnd
7.6.0-SNAPSHOT:

* Ubuntu 24.04 (WSLg): `java.linux.bndrun` and `cpp.linux.bndrun` brought up the workbench windows
  `java - Eclipse IDE (Ubuntu)` and `cpp - Eclipse IDE (Ubuntu)`, no error entries in the workspace log.
* Debian 13: headless check of `java.linux.bndrun` without GTK (the package sources were not reachable
  through the proxy): 0 `BundleException`, every bundle `ACTIV`, `STRTD` or `RSLVD`. The workbench was not started.

The other products use the same shared and platform files; they were not started in WSL.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `bnd run` returns immediately, nothing happens | bnd was started in the product folder; run it from the release folder with `jee/...` |
| `JAXP00010003` / entity size limit | use `bnd.sh`, it sets `jdk.xml.maxGeneralEntitySizeLimit=0` |
| `Unknown instruction` or no bundles for `bnd.identity;...type=org.eclipse.update.feature` | bnd is older than 7.6.0-SNAPSHOT |
| `posix_spawn` failures | `lib/jspawnhelper` of the JDK is not executable; `bnd.sh` falls back to `FORK` |
| No window on Linux | GTK 3 missing (`libgtk-3-0t64`) or no display (`DISPLAY`/`WAYLAND_DISPLAY`); in WSL check `wsl --version` for WSLg |
| `NoClassDefFoundError: org/xml/sax/SAXException` in p2 | `osgi.compatibility.bootdelegation=true` is missing (set in `eclipse.shared.bndrun`) |
| `NoClassDefFoundError: org/eclipse/swt/SWTError` after a launch that reported missing bundle files | the failed launch left a framework storage without those bundles; delete `generated/configuration-<os>` and launch again |
| Changed `-runvm`/`-runproperties` in the product have no effect | an include without `~` overwrote them; keep `-include: ~...` |
| Bundles that are no longer in `-runbundles` are still installed, stale state after a bundle change | delete `generated/configuration-<os>` (the equivalent of `-clean`); with `-runkeep` the launcher of bnd does not uninstall bundles of an earlier launch |

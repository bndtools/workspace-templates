# Eclipse EPP Standalone Product Templates

Select these fragments in the bndtools workspace wizard or via `bnd add fragment`.
Each release lives under its own subfolder (for example `2026-12/`). Within a
release, each product fragment requires the `shared` fragment through `index.bnd`;
`shared` provides the standalone repository indexes (`SimRel-2026-12`,
`EPP-2026-12`), shared launch configuration (`eclipse.shared.bndrun`), and
platform definitions (`platform.<os>.<arch>.bndrun`) under `epp.2026-12/shared/`.

## 2026-12

| Fragment | Path in Workspace | Eclipse EPP Package |
| --- | --- | --- |
| `2026-12/shared` | `epp.2026-12/shared/` | Shared standalone launch config, platform files, and OSGi indexes |
| `2026-12/committers` | [`epp.2026-12/committers/`](2026-12/committers/epp.2026-12/committers/README.md) | Eclipse IDE for Eclipse Committers |
| `2026-12/cpp` | [`epp.2026-12/cpp/`](2026-12/cpp/epp.2026-12/cpp/README.md) | Eclipse IDE for C/C++ Developers |
| `2026-12/dsl` | [`epp.2026-12/dsl/`](2026-12/dsl/epp.2026-12/dsl/README.md) | Eclipse DSL Tools |
| `2026-12/embedcpp` | [`epp.2026-12/embedcpp/`](2026-12/embedcpp/epp.2026-12/embedcpp/README.md) | Eclipse IDE for Embedded C/C++ Developers |
| `2026-12/java` | [`epp.2026-12/java/`](2026-12/java/epp.2026-12/java/README.md) | Eclipse IDE for Java Developers |
| `2026-12/jee` | [`epp.2026-12/jee/`](2026-12/jee/epp.2026-12/jee/README.md) | Eclipse IDE for Enterprise Java and Web Developers |
| `2026-12/modeling` | [`epp.2026-12/modeling/`](2026-12/modeling/epp.2026-12/modeling/README.md) | Eclipse Modeling Tools |
| `2026-12/php` | [`epp.2026-12/php/`](2026-12/php/epp.2026-12/php/README.md) | Eclipse IDE for PHP Developers |
| `2026-12/rcp` | [`epp.2026-12/rcp/`](2026-12/rcp/epp.2026-12/rcp/README.md) | Eclipse for RCP and RAP Developers |
| `2026-12/scout` | [`epp.2026-12/scout/`](2026-12/scout/epp.2026-12/scout/README.md) | Eclipse for Scout Developers |

## 2026-09 (archived)

| Fragment | Path in Workspace | Eclipse EPP Package |
| --- | --- | --- |
| `2026-09/shared` | `epp.2026-09/shared/` | Shared standalone launch config, platform files, and OSGi indexes |
| `2026-09/committers` | [`epp.2026-09/committers/`](2026-09/committers/epp.2026-09/committers/README.md) | Eclipse IDE for Eclipse Committers |
| `2026-09/cpp` | [`epp.2026-09/cpp/`](2026-09/cpp/epp.2026-09/cpp/README.md) | Eclipse IDE for C/C++ Developers |
| `2026-09/dsl` | [`epp.2026-09/dsl/`](2026-09/dsl/epp.2026-09/dsl/README.md) | Eclipse DSL Tools |
| `2026-09/embedcpp` | [`epp.2026-09/embedcpp/`](2026-09/embedcpp/epp.2026-09/embedcpp/README.md) | Eclipse IDE for Embedded C/C++ Developers |
| `2026-09/java` | [`epp.2026-09/java/`](2026-09/java/epp.2026-09/java/README.md) | Eclipse IDE for Java Developers |
| `2026-09/jee` | [`epp.2026-09/jee/`](2026-09/jee/epp.2026-09/jee/README.md) | Eclipse IDE for Enterprise Java and Web Developers |
| `2026-09/modeling` | [`epp.2026-09/modeling/`](2026-09/modeling/epp.2026-09/modeling/README.md) | Eclipse Modeling Tools |
| `2026-09/php` | [`epp.2026-09/php/`](2026-09/php/epp.2026-09/php/README.md) | Eclipse IDE for PHP Developers |
| `2026-09/rcp` | [`epp.2026-09/rcp/`](2026-09/rcp/epp.2026-09/rcp/README.md) | Eclipse for RCP and RAP Developers |
| `2026-09/scout` | [`epp.2026-09/scout/`](2026-09/scout/epp.2026-09/scout/README.md) | Eclipse for Scout Developers |

Adapted from [bnd-eclipse-epp-launch](https://github.com/peterkir/bnd-eclipse-epp-launch).

## Prerequisites and Launch

- **Java 25** (`-runee: JavaSE-25`, `-Dosgi.requiredJavaVersion=25`).
- **bnd 7.6.0-SNAPSHOT** or newer (required for Eclipse feature resolution via `type=org.eclipse.update.feature`).
- Lift the JDK XML entity size limits when invoking `bnd` on the SimRel index:

```bash
cd epp.2026-12
java -Djdk.xml.maxGeneralEntitySizeLimit=0 -Djdk.xml.totalEntitySizeLimit=0 \
  -jar ~/biz.aQute.bnd.jar run java/java.macosx.bndrun
```

Replace `java/java.macosx.bndrun` with `<product>/<product>.<os>.bndrun`
(`linux`, `macosx`, or `win32`). Each `.bndrun` uses `-standalone` and does not
depend on the surrounding workspace repositories.

---
name: new-eclipse-release
description: Add new Eclipse Platform and Simultaneous Release (SimRel) workspace template fragments to bndtools/workspace-templates, generate and commit their P2 OSGi indexes, archive the previous release in index.bnd, update eclipse-apps references, and validate with the testbed.
---

# Adding a New Eclipse Release

Use this workflow whenever a new Eclipse Platform version (`<pv>`, e.g. `4.42`) and matching Simultaneous Release (`<YYYY-MM>`, e.g. `2026-12`) are published.

## 1. Verify Release Tags on `download.eclipse.org`

Fetch the `compositeContent.jar` for both repositories and read the child locations:

```bash
TMPDIR=$(mktemp -d)
curl -fsSL -o "$TMPDIR/p_cc.jar" "https://download.eclipse.org/eclipse/updates/<pv>/compositeContent.jar"
unzip -p "$TMPDIR/p_cc.jar" compositeContent.xml

curl -fsSL -o "$TMPDIR/s_cc.jar" "https://download.eclipse.org/releases/<YYYY-MM>/compositeContent.jar"
unzip -p "$TMPDIR/s_cc.jar" compositeContent.xml
rm -rf "$TMPDIR"
```

Record:
- **Platform reltag**: `R-<pv>-<YYYYMMDDHHMM>` (from Platform `compositeContent.xml` `<child location='...'/>`).
- **SimRel reltag**: `<YYYYMMDDHHMM>` (the timestamp child from SimRel `compositeContent.xml`; ignore the `../../technology/epp/packages/<YYYY-MM>/` child).

Double-check that `<pv>` and `<YYYY-MM>` match (Eclipse releases every 3 months: `03`, `06`, `09`, `12`; platform minor version increments by `0.01` each quarter).

## 2. Create the Two Fragment Directories and `.bnd` Files

Create:
- `eclipse/eclipse_<pv>_platform/cnf/ext/eclipse_<pv>_platform.bnd`
- `eclipse/eclipse_<pv>_simrel_<YYYY-MM>/cnf/ext/eclipse_<pv>_simrel_<YYYY-MM>.bnd`

Copy the previous release's `.bnd` files and update every version, SimRel date, reltag, property name, selector, and `-plugin.*` key consistently.

### Platform template (`eclipse/eclipse_<pv>_platform/cnf/ext/eclipse_<pv>_platform.bnd`)

```properties
# Eclipse Platform Release repository
eclipse.platform.baseurl = https://download.eclipse.org/eclipse/updates

eclipse.platform.version.<pv> = <pv>
eclipse.platform.reltag.<PLATFORM_RELTAG> = <PLATFORM_RELTAG>

# p2 repository: reads the p2 site directly; location is the generated index file.
eclipse.repo.<pv>.p2: \
    aQute.bnd.repository.p2.provider.P2Repository; \
        name     = 'Eclipse Platform ${eclipse.platform.version.<pv>} <P2>'; \
        url      = '${eclipse.platform.baseurl}/${eclipse.platform.version.<pv>}'; \
        location = '${.}/eclipse_${eclipse.platform.version.<pv>}_platform_p2.index.xml.gz'; \
        cache    = '${build}/cache/ecl_${eclipse.platform.version.<pv>}'

# Indexed OSGi repository: uses index.xml.gz inside the p2 index archive, cached under cnf/cache.
eclipse.repo.<pv>.osgi: \
    aQute.bnd.repository.osgi.OSGiRepository; \
        name      = 'Eclipse Platform ${eclipse.platform.version.<pv>} <OSGi>'; \
        locations = '${fileuri;${.}/eclipse_${eclipse.platform.version.<pv>}_platform_p2.index.xml.gz}'; \
        cache     = '${build}/cache/ecl_${eclipse.platform.version.<pv>}'

# OSGiRepository requires the P2Repository index to be created first.
# indexed=false selects P2Repository and creates the index from download.eclipse.org.
# indexed=true selects OSGiRepository and uses the generated *_p2.index.xml.gz.
indexed.ecl-<pv> = true

# Exactly one repository is active, selected by indexed.
-plugin.eclipse.repo.<pv>.p2: ${if;${indexed.ecl-<pv>};;${eclipse.repo.<pv>.p2}}
-plugin.eclipse.repo.<pv>.osgi: ${if;${indexed.ecl-<pv>};${eclipse.repo.<pv>.osgi};}
```

### SimRel template (`eclipse/eclipse_<pv>_simrel_<YYYY-MM>/cnf/ext/eclipse_<pv>_simrel_<YYYY-MM>.bnd`)

```properties
# Eclipse Simultaneous Release repository
eclipse.simrel.baseurl = https://download.eclipse.org/releases

eclipse.platform.version.<pv>      = <pv>
eclipse.simrel.version.<YYYY-MM>     = <YYYY-MM>
eclipse.simrel.reltag.<SIMREL_RELTAG> = <SIMREL_RELTAG>

# p2 repository: reads the p2 site directly; location is the generated index file.
eclipse.repo.<YYYY-MM>.p2: \
    aQute.bnd.repository.p2.provider.P2Repository; \
        name     = 'Eclipse SimRel ${eclipse.platform.version.<pv>}/${eclipse.simrel.version.<YYYY-MM>} <P2>'; \
        url      = '${eclipse.simrel.baseurl}/${eclipse.simrel.version.<YYYY-MM>}'; \
        location = '${.}/eclipse_${eclipse.platform.version.<pv>}_simrel_${eclipse.simrel.version.<YYYY-MM>}_p2.index.xml.gz'; \
        cache    = '${build}/cache/ecl_${eclipse.simrel.version.<YYYY-MM>}'

# Indexed OSGi repository: uses index.xml.gz inside the p2 index archive, cached under cnf/cache.
eclipse.repo.<YYYY-MM>.osgi: \
    aQute.bnd.repository.osgi.OSGiRepository; \
        name      = 'Eclipse SimRel ${eclipse.platform.version.<pv>}/${eclipse.simrel.version.<YYYY-MM>} <OSGi>'; \
        locations = '${fileuri;${.}/eclipse_${eclipse.platform.version.<pv>}_simrel_${eclipse.simrel.version.<YYYY-MM>}_p2.index.xml.gz}'; \
        cache     = '${build}/cache/ecl_${eclipse.simrel.version.<YYYY-MM>}'

# OSGiRepository requires the P2Repository index to be created first.
# indexed=false selects P2Repository and creates the index from download.eclipse.org.
# indexed=true selects OSGiRepository and uses the generated *_p2.index.xml.gz.
indexed.ecl-<YYYY-MM> = true

# Exactly one repository is active, selected by indexed.
-plugin.eclipse.simrel_<YYYY-MM>.p2: ${if;${indexed.ecl-<YYYY-MM>};;${eclipse.repo.<YYYY-MM>.p2}}
-plugin.eclipse.simrel_<YYYY-MM>.osgi: ${if;${indexed.ecl-<YYYY-MM>};${eclipse.repo.<YYYY-MM>.osgi};}
```

## 3. Generate and Verify the `*_p2.index.xml.gz` Files

Generate both indexes in a temporary bnd workspace (for example under `testbed/work/`, which is gitignored) so no `build/cache` or downloaded bundles ever land inside the template folders.

Requirements:
- Use Java 21+ (`JAVA_HOME`) and a recent bnd CLI jar (bnd 7.6+ writes `location` directly as the `.xml.gz` file; older bnd 7.3 writes a directory containing `index.xml.gz`).
- If `HTTPS_PROXY`/`HTTP_PROXY` is set in the environment, pass `-Dhttp.proxyHost=... -Dhttp.proxyPort=... -Dhttps.proxyHost=... -Dhttps.proxyPort=...` to `java`.
- In the temporary workspace, flip `indexed.ecl-<pv> = false` and `indexed.ecl-<YYYY-MM> = false` and run `bnd repo refresh`.
- If `eclipse-epp-products/<YYYY-MM>/shared/epp.<YYYY-MM>/shared/index/simrel-<YYYY-MM>.xml.gz` already exists in the repo, verify its resource count and `https://download.eclipse.org/` URLs — it indexes the same `https://download.eclipse.org/releases/<YYYY-MM>/` site and can be reused directly.

**Verify index completeness (important):**
`P2Repository` can silently skip bundles if parallel downloads hit transient connection errors, producing a partial index. Always check:
1. `gzip -t <file>` succeeds.
2. Resource count (`gzip -dc <file> | grep -c '<resource>'`) is at least as large as the `classifier='osgi.bundle'` count in the remote `artifacts.jar` and comparable to the previous release (~1000+ for Platform, ~5000+ for SimRel).
3. If the count is low, delete the partial `.index.xml.gz` while keeping the `urlcache` (`HOME` / `-Duser.home`) and re-run `bnd repo refresh` until the resource count stabilizes across two consecutive passes.

Copy only the two verified `*_p2.index.xml.gz` files into:
- `eclipse/eclipse_<pv>_platform/cnf/ext/eclipse_<pv>_platform_p2.index.xml.gz`
- `eclipse/eclipse_<pv>_simrel_<YYYY-MM>/cnf/ext/eclipse_<pv>_simrel_<YYYY-MM>_p2.index.xml.gz`

Ensure both committed `.bnd` files have `indexed.ecl-... = true` and delete the temporary workspace.

## 4. Update `index.bnd` and Docs

1. **`index.bnd`**:
   - Add the new Platform and SimRel entries at the top of the Eclipse block:
     - `bndtools/workspace-templates/eclipse/eclipse_<pv>_platform` (`name="Eclipse Platform <pv>"`, `description="Eclipse Platform <PLATFORM_RELTAG>"`)
     - `bndtools/workspace-templates/eclipse/eclipse_<pv>_simrel_<YYYY-MM>` (`name="Eclipse SimRel <pv>/<YYYY-MM>"`, `description="Eclipse Simultaneous Release <pv>/<SIMREL_RELTAG>"`)
   - Mark the previous release's Platform and SimRel entries with `archived=true`.
   - Update every `require="...eclipse_<prev>_platform"` in the `eclipse-apps` entries (`headless`, `ui`, `app-ui`, `tray-app`, `swtbot-tests`) to `eclipse_<pv>_platform`.
2. **`eclipse-apps/README.md`**: update the referenced Eclipse Platform version to `<pv>`.
3. **`eclipse/README.md`**: update the version examples to `<pv>` and `<YYYY-MM>`.

## 5. Validate with the Testbed

Run the testbed against the new Eclipse fragments and the `eclipse-apps` fragments (using Java 21+):

```bash
bash testbed/testbed.sh --list
bash testbed/testbed.sh \
  --fragment eclipse__eclipse_<pv>_platform \
  --fragment eclipse__eclipse_<pv>_simrel_<YYYY-MM> \
  --fragment eclipse-apps__headless \
  --fragment eclipse-apps__ui \
  --fragment eclipse-apps__app-ui \
  --fragment eclipse-apps__tray-app \
  --fragment eclipse-apps__swtbot-tests \
  --skip-run
```

If running in an interactive/GUI environment, also run `eclipse-apps__headless` without `--skip-run` to confirm runtime launch. Verify `git status` shows only the new fragments, updated `index.bnd`, and docs (no `testbed/work/`, `build/cache/`, or downloaded bundles).

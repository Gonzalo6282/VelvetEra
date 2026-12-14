#!/usr/bin/env python3
"""Writes VelvetEra.xcodeproj/project.pbxproj (folder-synced groups, objectVersion 77).
Run from the repo root: python3 VelvetEra/Tools/genproj.py VelvetEra"""
import hashlib, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "VelvetEra"
SLICE_VERSION = "0.7.1"
SLICE_PRODUCTS = ["SliceUI", "SlicePurchases", "SliceAnalytics", "SliceRating"]

def uid(name):
    return hashlib.md5(("velvet." + name).encode()).hexdigest()[:24].upper()

I = {k: uid(k) for k in """
project main_group products_group app_group app_target app_product app_sources app_frameworks app_resources
pkg_kit pkg_slice prod_kit bf_kit proj_cfgs proj_debug proj_release app_cfgs app_debug app_release
widget_group widget_target widget_product widget_sources widget_frameworks widget_resources app_embed embed_file
dep proxy prod_kit_w bf_kit_w widget_cfgs widget_debug widget_release shared_group
""".split()}
for p in SLICE_PRODUCTS:
    I["prod_" + p] = uid("prod_" + p)
    I["bf_" + p] = uid("bf_" + p)

def settings(d, indent="\t\t\t\t"):
    out = []
    for k, v in d.items():
        k = f'"{k}"' if not k.replace("_", "").isalnum() else k
        out.append(f'{indent}{k} = "{v}";')
    return "\n".join(out)

common = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ENABLE_MODULES": "YES",
    "DEVELOPMENT_TEAM": "RWU3CTWA22",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "IPHONEOS_DEPLOYMENT_TARGET": "18.0",
    "SWIFT_VERSION": "6.0",
    "SWIFT_APPROACHABLE_CONCURRENCY": "YES",
}
proj_debug = {**common, "DEBUG_INFORMATION_FORMAT": "dwarf", "ONLY_ACTIVE_ARCH": "YES", "ENABLE_TESTABILITY": "YES",
              "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "GCC_OPTIMIZATION_LEVEL": "0"}
proj_release = {**common, "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym", "SWIFT_COMPILATION_MODE": "wholemodule"}

app = {
    "PRODUCT_NAME": "VelvetEra",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.sliceoflife.velvetera",
    "SDKROOT": "iphoneos",
    "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
    "SUPPORTS_MACCATALYST": "NO",
    "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
    "SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD": "NO",
    "TARGETED_DEVICE_FAMILY": "1,2",
    "CODE_SIGN_STYLE": "Automatic",
    # App Group shared with the widgets (group.com.sliceoflife.velvetera).
    "CODE_SIGN_ENTITLEMENTS": "Config/VelvetEra.entitlements",
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "GENERATE_INFOPLIST_FILE": "YES",
    "INFOPLIST_FILE": "Config/VelvetEra-Info.plist",
    "INFOPLIST_KEY_CFBundleDisplayName": "Velvet Era",
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
    # iPad: every orientation (needed for Split View and Stage Manager).
    "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad": "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
    # App Store screenshots: build with VE_TEST_FLAGS=VETEST for the demo mode (app target only).
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "$(inherited) $(VE_TEST_FLAGS)",
    "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.lifestyle",
    "INFOPLIST_KEY_UIUserInterfaceStyle": "Light",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks",
    "MARKETING_VERSION": "1.1",
    "CURRENT_PROJECT_VERSION": "1",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
}
# Home Screen and Lock Screen widgets (1.1). Same version as the app.
widget = {
    "PRODUCT_NAME": "VelvetWidgets",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.sliceoflife.velvetera.widgets",
    "SDKROOT": "iphoneos",
    "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
    "TARGETED_DEVICE_FAMILY": "1,2",
    "CODE_SIGN_STYLE": "Automatic",
    "CODE_SIGN_ENTITLEMENTS": "Config/Widgets.entitlements",
    "GENERATE_INFOPLIST_FILE": "YES",
    "INFOPLIST_FILE": "Config/Widgets-Info.plist",
    "INFOPLIST_KEY_CFBundleDisplayName": "Velvet Era",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks",
    "SKIP_INSTALL": "YES",
    "MARKETING_VERSION": app["MARKETING_VERSION"],
    "CURRENT_PROJECT_VERSION": app["CURRENT_PROJECT_VERSION"],
    "SWIFT_EMIT_LOC_STRINGS": "NO",
}

def cfg(id_, name, s):
    return f"""\t\t{id_} /* {name} */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{settings(s)}
\t\t\t}};
\t\t\tname = {name};
\t\t}};"""

def cfglist(id_, debug, release, comment):
    return f"""\t\t{id_} /* Build configuration list for {comment} */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{debug} /* Debug */,
\t\t\t\t{release} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};"""

def phase(id_, isa, files=(), extra=""):
    fl = "".join(f"\t\t\t\t{f},\n" for f in files)
    return f"""\t\t{id_} = {{
\t\t\tisa = {isa};
\t\t\tbuildActionMask = 2147483647;{extra}
\t\t\tfiles = (
{fl}\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};"""

products = ["Kit"] + SLICE_PRODUCTS
bf_ids = [(I['bf_kit'], 'VelvetKit')] + [(I['bf_' + p], p) for p in SLICE_PRODUCTS]
prod_ids = [(I['prod_kit'], 'VelvetKit')] + [(I['prod_' + p], p) for p in SLICE_PRODUCTS]

buildfiles = "\n".join(f"\t\t{b} /* {n} in Frameworks */ = {{isa = PBXBuildFile; productRef = {pr} /* {n} */; }};"
                       for (b, n), (pr, _) in zip(bf_ids, prod_ids))
proddeps = "\n".join(
    f"""\t\t{I['prod_kit']} /* VelvetKit */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tproductName = VelvetKit;
\t\t}};""" if n == 'VelvetKit' else
    f"""\t\t{pr} /* {n} */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {I['pkg_slice']} /* XCRemoteSwiftPackageReference "SliceLibrary" */;
\t\t\tproductName = {n};
\t\t}};""" for pr, n in prod_ids)

p = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 77;
\tobjects = {{

/* Begin PBXBuildFile section */
{buildfiles}
\t\t{I['bf_kit_w']} /* VelvetKit in Frameworks */ = {{isa = PBXBuildFile; productRef = {I['prod_kit_w']} /* VelvetKit */; }};
\t\t{I['embed_file']} /* VelvetWidgets.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {I['widget_product']} /* VelvetWidgets.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
\t\t{I['proxy']} = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {I['project']} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {I['widget_target']};
\t\t\tremoteInfo = VelvetWidgets;
\t\t}};
/* End PBXContainerItemProxy section */

/* Begin PBXCopyFilesBuildPhase section */
{phase(I['app_embed'], 'PBXCopyFilesBuildPhase', [I['embed_file'] + ' /* VelvetWidgets.appex in Embed Foundation Extensions */'], chr(10) + chr(9)*3 + 'dstPath = "";' + chr(10) + chr(9)*3 + 'dstSubfolderSpec = 13;' + chr(10) + chr(9)*3 + 'name = "Embed Foundation Extensions";')}
/* End PBXCopyFilesBuildPhase section */

/* Begin PBXFileReference section */
\t\t{uid('storekit_ref')} /* VelvetEra.storekit */ = {{isa = PBXFileReference; lastKnownFileType = text.json.xcstorekit; path = Config/VelvetEra.storekit; sourceTree = "<group>"; }};
\t\t{I['app_product']} /* VelvetEra.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = VelvetEra.app; sourceTree = BUILT_PRODUCTS_DIR; }};
\t\t{I['widget_product']} /* VelvetWidgets.appex */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = VelvetWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};
/* End PBXFileReference section */

/* Begin PBXFileSystemSynchronizedRootGroup section */
\t\t{I['app_group']} /* App */ = {{
\t\t\tisa = PBXFileSystemSynchronizedRootGroup;
\t\t\tpath = App;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{I['shared_group']} /* Shared */ = {{
\t\t\tisa = PBXFileSystemSynchronizedRootGroup;
\t\t\tpath = Shared;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{I['widget_group']} /* Widgets */ = {{
\t\t\tisa = PBXFileSystemSynchronizedRootGroup;
\t\t\tpath = Widgets;
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXFileSystemSynchronizedRootGroup section */

/* Begin PBXFrameworksBuildPhase section */
{phase(I['app_frameworks'], 'PBXFrameworksBuildPhase', [f"{b} /* {n} in Frameworks */" for b, n in bf_ids])}
{phase(I['widget_frameworks'], 'PBXFrameworksBuildPhase', [I['bf_kit_w'] + ' /* VelvetKit in Frameworks */'])}
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{I['main_group']} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{I['app_group']} /* App */,
\t\t\t\t{I['widget_group']} /* Widgets */,
\t\t\t\t{I['shared_group']} /* Shared */,
\t\t\t\t{uid('storekit_ref')} /* VelvetEra.storekit */,
\t\t\t\t{I['products_group']} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{I['products_group']} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{I['app_product']} /* VelvetEra.app */,
\t\t\t\t{I['widget_product']} /* VelvetWidgets.appex */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{I['app_target']} /* VelvetEra */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {I['app_cfgs']} /* Build configuration list for PBXNativeTarget "VelvetEra" */;
\t\t\tbuildPhases = (
\t\t\t\t{I['app_sources']} /* Sources */,
\t\t\t\t{I['app_frameworks']} /* Frameworks */,
\t\t\t\t{I['app_resources']} /* Resources */,
\t\t\t\t{I['app_embed']} /* Embed Foundation Extensions */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{I['dep']} /* PBXTargetDependency */,
\t\t\t);
\t\t\tfileSystemSynchronizedGroups = (
\t\t\t\t{I['app_group']} /* App */,
\t\t\t\t{I['shared_group']} /* Shared */,
\t\t\t);
\t\t\tname = VelvetEra;
\t\t\tpackageProductDependencies = (
{"".join(f"{chr(9)*4}{pr} /* {n} */,{chr(10)}" for pr, n in prod_ids)}\t\t\t);
\t\t\tproductName = VelvetEra;
\t\t\tproductReference = {I['app_product']} /* VelvetEra.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
\t\t{I['widget_target']} /* VelvetWidgets */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {I['widget_cfgs']} /* Build configuration list for PBXNativeTarget "VelvetWidgets" */;
\t\t\tbuildPhases = (
\t\t\t\t{I['widget_sources']} /* Sources */,
\t\t\t\t{I['widget_frameworks']} /* Frameworks */,
\t\t\t\t{I['widget_resources']} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tfileSystemSynchronizedGroups = (
\t\t\t\t{I['widget_group']} /* Widgets */,
\t\t\t\t{I['shared_group']} /* Shared */,
\t\t\t);
\t\t\tname = VelvetWidgets;
\t\t\tpackageProductDependencies = (
\t\t\t\t{I['prod_kit_w']} /* VelvetKit */,
\t\t\t);
\t\t\tproductName = VelvetWidgets;
\t\t\tproductReference = {I['widget_product']} /* VelvetWidgets.appex */;
\t\t\tproductType = "com.apple.product-type.app-extension";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{I['project']} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 2610;
\t\t\t\tLastUpgradeCheck = 2610;
\t\t\t}};
\t\t\tbuildConfigurationList = {I['proj_cfgs']} /* Build configuration list for PBXProject "VelvetEra" */;
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {I['main_group']};
\t\t\tminimizedProjectReferenceProxies = 1;
\t\t\tpackageReferences = (
\t\t\t\t{I['pkg_kit']} /* XCLocalSwiftPackageReference "Packages/VelvetKit" */,
\t\t\t\t{I['pkg_slice']} /* XCRemoteSwiftPackageReference "SliceLibrary" */,
\t\t\t);
\t\t\tpreferredProjectObjectVersion = 77;
\t\t\tproductRefGroup = {I['products_group']} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{I['app_target']} /* VelvetEra */,
\t\t\t\t{I['widget_target']} /* VelvetWidgets */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
{phase(I['app_resources'], 'PBXResourcesBuildPhase')}
{phase(I['widget_resources'], 'PBXResourcesBuildPhase')}
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
{phase(I['app_sources'], 'PBXSourcesBuildPhase')}
{phase(I['widget_sources'], 'PBXSourcesBuildPhase')}
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{I['dep']} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {I['widget_target']} /* VelvetWidgets */;
\t\t\ttargetProxy = {I['proxy']} /* PBXContainerItemProxy */;
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
{cfg(I['proj_debug'], 'Debug', proj_debug)}
{cfg(I['proj_release'], 'Release', proj_release)}
{cfg(I['app_debug'], 'Debug', app)}
{cfg(I['app_release'], 'Release', app)}
{cfg(I['widget_debug'], 'Debug', widget)}
{cfg(I['widget_release'], 'Release', widget)}
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
{cfglist(I['proj_cfgs'], I['proj_debug'], I['proj_release'], 'PBXProject "VelvetEra"')}
{cfglist(I['app_cfgs'], I['app_debug'], I['app_release'], 'PBXNativeTarget "VelvetEra"')}
{cfglist(I['widget_cfgs'], I['widget_debug'], I['widget_release'], 'PBXNativeTarget "VelvetWidgets"')}
/* End XCConfigurationList section */

/* Begin XCLocalSwiftPackageReference section */
\t\t{I['pkg_kit']} /* XCLocalSwiftPackageReference "Packages/VelvetKit" */ = {{
\t\t\tisa = XCLocalSwiftPackageReference;
\t\t\trelativePath = Packages/VelvetKit;
\t\t}};
/* End XCLocalSwiftPackageReference section */

/* Begin XCRemoteSwiftPackageReference section */
\t\t{I['pkg_slice']} /* XCRemoteSwiftPackageReference "SliceLibrary" */ = {{
\t\t\tisa = XCRemoteSwiftPackageReference;
\t\t\trepositoryURL = "https://github.com/Gonzalo6282/SliceLibrary.git";
\t\t\trequirement = {{
\t\t\t\tkind = exactVersion;
\t\t\t\tversion = {SLICE_VERSION};
\t\t\t}};
\t\t}};
/* End XCRemoteSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
{proddeps}
\t\t{I['prod_kit_w']} /* VelvetKit */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tproductName = VelvetKit;
\t\t}};
/* End XCSwiftPackageProductDependency section */
\t}};
\trootObject = {I['project']} /* Project object */;
}}
"""
out = os.path.join(root, "VelvetEra.xcodeproj")
os.makedirs(out, exist_ok=True)
open(os.path.join(out, "project.pbxproj"), "w").write(p)
print("wrote", out)

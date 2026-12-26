#!/usr/bin/env python3
"""
Generates a clean, deterministic UXTrainer.xcodeproj with:
- UXTrainer (iOS App)
- UXTrainerWidget (WidgetKit Extension, embedded in PlugIns)
- Local Swift Package dependency: Packages/UXTrainerCore
"""
import hashlib
import os
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
PROJ_DIR = REPO_ROOT / "UXTrainer.xcodeproj"
SCHEMES_DIR = PROJ_DIR / "xcshareddata" / "xcschemes"


def uid(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


APP_SOURCES = [
    "UXTrainer/App/UXTrainerApp.swift",
    "UXTrainer/App/AppState.swift",
    "UXTrainer/Design/GlassStyles.swift",
    "UXTrainer/Services/ContentRepository.swift",
    "UXTrainer/Services/NotificationService.swift",
    "UXTrainer/Services/SoundService.swift",
    "UXTrainer/Services/SpotlightIndexer.swift",
    "UXTrainer/Services/TelegramSyncService.swift",
    "UXTrainer/Components/AvatarView.swift",
    "UXTrainer/Components/AwardMedalView.swift",
    "UXTrainer/Components/HangingKeglOverlay.swift",
    "UXTrainer/Components/IllustrationView.swift",
    "UXTrainer/Components/KeglResultScene.swift",
    "UXTrainer/Components/MoltiView.swift",
    "UXTrainer/Components/ShareCards.swift",
    "UXTrainer/Components/SkillRadarChart.swift",
    "UXTrainer/Views/HomeView.swift",
    "UXTrainer/Views/CalendarView.swift",
    "UXTrainer/Views/RoadmapView.swift",
    "UXTrainer/Views/TracksView.swift",
    "UXTrainer/Views/SearchTabView.swift",
    "UXTrainer/Views/LessonView.swift",
    "UXTrainer/Views/QuizView.swift",
    "UXTrainer/Views/OnboardingView.swift",
    "UXTrainer/Views/ProfileView.swift",
    "UXTrainer/Views/SettingsView.swift",
]

APP_RESOURCES = [
    "UXTrainer/Assets.xcassets",
    "UXTrainer/Resources/content.json",
    "UXTrainer/Resources/content.en.json",
    "UXTrainer/Resources/illustrations.json",
    "UXTrainer/Resources/illustrations.en.json",
    "UXTrainer/Resources/molti",
]

WIDGET_SOURCES = [
    "UXTrainerWidget/UXTrainerWidget.swift",
]

WIDGET_RESOURCES = [
    "UXTrainerWidget/Assets.xcassets",
]

EXTRA_FILES = [
    "UXTrainer/Info.plist",
    "UXTrainer/UXTrainer.entitlements",
    "UXTrainerWidget/Info.plist",
    "UXTrainerWidget/UXTrainerWidget.entitlements",
]


def file_type(path: str) -> str:
    if path.endswith(".swift"):
        return "sourcecode.swift"
    if path.endswith(".xcassets"):
        return "folder.assetcatalog"
    if path.endswith(".json"):
        return "text.json"
    if path.endswith(".plist"):
        return "text.plist.xml"
    if path.endswith(".entitlements"):
        return "text.plist.entitlements"
    if path.endswith("/molti") or os.path.isdir(REPO_ROOT / path):
        return "folder"
    return "text"


def generate():
    PROJ_DIR.mkdir(parents=True, exist_ok=True)
    SCHEMES_DIR.mkdir(parents=True, exist_ok=True)

    # Stable IDs
    root_obj = uid("root_project")
    main_group = uid("main_group")
    products_group = uid("products_group")
    app_group = uid("app_group")
    widget_group = uid("widget_group")
    pkg_ref = uid("pkg_local_UXTrainerCore")
    pkg_prod_app = uid("pkg_prod_UXTrainerCore_app")
    pkg_prod_widget = uid("pkg_prod_UXTrainerCore_widget")
    pkg_bf_app = uid("bf_pkg_UXTrainerCore_app")
    pkg_bf_widget = uid("bf_pkg_UXTrainerCore_widget")

    app_product = uid("product_UXTrainer.app")
    widget_product = uid("product_UXTrainerWidget.appex")
    embed_widget_bf = uid("bf_embed_UXTrainerWidget")

    app_target = uid("target_UXTrainer")
    widget_target = uid("target_UXTrainerWidget")
    target_dep = uid("target_dep_widget")
    container_proxy = uid("container_proxy_widget")

    app_sources_phase = uid("phase_app_sources")
    app_frameworks_phase = uid("phase_app_frameworks")
    app_resources_phase = uid("phase_app_resources")
    app_embed_phase = uid("phase_app_embed_extensions")

    widget_sources_phase = uid("phase_widget_sources")
    widget_frameworks_phase = uid("phase_widget_frameworks")
    widget_resources_phase = uid("phase_widget_resources")

    proj_cfg_list = uid("cfglist_project")
    proj_debug = uid("cfg_project_debug")
    proj_release = uid("cfg_project_release")

    app_cfg_list = uid("cfglist_app")
    app_debug = uid("cfg_app_debug")
    app_release = uid("cfg_app_release")

    widget_cfg_list = uid("cfglist_widget")
    widget_debug = uid("cfg_widget_debug")
    widget_release = uid("cfg_widget_release")

    file_refs = []
    build_files = []

    def add_file(rel_path: str, build_phase_list=None, tag="app"):
        fref = uid(f"fref_{rel_path}")
        name = os.path.basename(rel_path)
        ftype = file_type(rel_path)
        file_refs.append(
            f'\t\t{fref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; name = "{name}"; path = "{rel_path}"; sourceTree = SOURCE_ROOT; }};'
        )
        if build_phase_list is not None:
            bf = uid(f"bf_{tag}_{rel_path}")
            build_files.append(
                f'\t\t{bf} /* {name} */ = {{isa = PBXBuildFile; fileRef = {fref} /* {name} */; }};'
            )
            build_phase_list.append((bf, name))
        return fref, name

    app_src_bfs = []
    app_res_bfs = []
    widget_src_bfs = []
    widget_res_bfs = []
    app_group_refs = []
    widget_group_refs = []

    for p in APP_SOURCES:
        fref, name = add_file(p, app_src_bfs, "app")
        app_group_refs.append((fref, name))
    for p in APP_RESOURCES:
        fref, name = add_file(p, app_res_bfs, "app")
        app_group_refs.append((fref, name))
    for p in WIDGET_SOURCES:
        fref, name = add_file(p, widget_src_bfs, "widget")
        widget_group_refs.append((fref, name))
    for p in WIDGET_RESOURCES:
        fref, name = add_file(p, widget_res_bfs, "widget")
        widget_group_refs.append((fref, name))
    for p in EXTRA_FILES:
        fref, name = add_file(p, None)
        if p.startswith("UXTrainerWidget/"):
            widget_group_refs.append((fref, name))
        else:
            app_group_refs.append((fref, name))

    # Products & package build files
    file_refs.append(
        f'\t\t{app_product} /* UXTrainer.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = UXTrainer.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
    )
    file_refs.append(
        f'\t\t{widget_product} /* UXTrainerWidget.appex */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = UXTrainerWidget.appex; sourceTree = BUILT_PRODUCTS_DIR; }};'
    )
    build_files.append(
        f'\t\t{pkg_bf_app} /* UXTrainerCore in Frameworks */ = {{isa = PBXBuildFile; productRef = {pkg_prod_app} /* UXTrainerCore */; }};'
    )
    build_files.append(
        f'\t\t{pkg_bf_widget} /* UXTrainerCore in Frameworks */ = {{isa = PBXBuildFile; productRef = {pkg_prod_widget} /* UXTrainerCore */; }};'
    )
    build_files.append(
        f'\t\t{embed_widget_bf} /* UXTrainerWidget.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {widget_product} /* UXTrainerWidget.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};'
    )

    def fmt_list(items):
        return "\n".join(f"\t\t\t\t{i} /* {n} */," for i, n in items)

    pbx = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{chr(10).join(build_files)}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
\t\t{container_proxy} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {root_obj} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {widget_target};
\t\t\tremoteInfo = UXTrainerWidget;
\t\t}};
/* End PBXContainerItemProxy section */

/* Begin PBXCopyFilesBuildPhase section */
\t\t{app_embed_phase} /* Embed Foundation Extensions */ = {{
\t\t\tisa = PBXCopyFilesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tdstPath = "";
\t\t\tdstSubfolderSpec = 13;
\t\t\tfiles = (
\t\t\t\t{embed_widget_bf} /* UXTrainerWidget.appex in Embed Foundation Extensions */,
\t\t\t);
\t\t\tname = "Embed Foundation Extensions";
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXCopyFilesBuildPhase section */

/* Begin PBXFileReference section */
{chr(10).join(file_refs)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{app_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{pkg_bf_app} /* UXTrainerCore in Frameworks */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{widget_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{pkg_bf_widget} /* UXTrainerCore in Frameworks */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{main_group} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{app_group} /* UXTrainer */,
\t\t\t\t{widget_group} /* UXTrainerWidget */,
\t\t\t\t{products_group} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{products_group} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{app_product} /* UXTrainer.app */,
\t\t\t\t{widget_product} /* UXTrainerWidget.appex */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{app_group} /* UXTrainer */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{fmt_list(app_group_refs)}
\t\t\t);
\t\t\tname = UXTrainer;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{widget_group} /* UXTrainerWidget */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{fmt_list(widget_group_refs)}
\t\t\t);
\t\t\tname = UXTrainerWidget;
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{app_target} /* UXTrainer */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {app_cfg_list} /* Build configuration list for PBXNativeTarget "UXTrainer" */;
\t\t\tbuildPhases = (
\t\t\t\t{app_sources_phase} /* Sources */,
\t\t\t\t{app_frameworks_phase} /* Frameworks */,
\t\t\t\t{app_resources_phase} /* Resources */,
\t\t\t\t{app_embed_phase} /* Embed Foundation Extensions */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{target_dep} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = UXTrainer;
\t\t\tpackageProductDependencies = (
\t\t\t\t{pkg_prod_app} /* UXTrainerCore */,
\t\t\t);
\t\t\tproductName = UXTrainer;
\t\t\tproductReference = {app_product} /* UXTrainer.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
\t\t{widget_target} /* UXTrainerWidget */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {widget_cfg_list} /* Build configuration list for PBXNativeTarget "UXTrainerWidget" */;
\t\t\tbuildPhases = (
\t\t\t\t{widget_sources_phase} /* Sources */,
\t\t\t\t{widget_frameworks_phase} /* Frameworks */,
\t\t\t\t{widget_resources_phase} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = UXTrainerWidget;
\t\t\tpackageProductDependencies = (
\t\t\t\t{pkg_prod_widget} /* UXTrainerCore */,
\t\t\t);
\t\t\tproductName = UXTrainerWidget;
\t\t\tproductReference = {widget_product} /* UXTrainerWidget.appex */;
\t\t\tproductType = "com.apple.product-type.app-extension";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{root_obj} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1600;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t}};
\t\t\tbuildConfigurationList = {proj_cfg_list} /* Build configuration list for PBXProject "UXTrainer" */;
\t\t\tcompatibilityVersion = "Xcode 15.0";
\t\t\tdevelopmentRegion = ru;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\tru,
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {main_group};
\t\t\tpackageReferences = (
\t\t\t\t{pkg_ref} /* XCLocalSwiftPackageReference "Packages/UXTrainerCore" */,
\t\t\t);
\t\t\tproductRefGroup = {products_group} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{app_target} /* UXTrainer */,
\t\t\t\t{widget_target} /* UXTrainerWidget */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{app_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{fmt_list(app_res_bfs)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{widget_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{fmt_list(widget_res_bfs)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{app_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{fmt_list(app_src_bfs)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{widget_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{fmt_list(widget_src_bfs)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{target_dep} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {widget_target} /* UXTrainerWidget */;
\t\t\ttargetProxy = {container_proxy} /* PBXContainerItemProxy */;
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
\t\t{proj_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 18.0;
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 6.0;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{proj_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 18.0;
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_VERSION = 6.0;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{app_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = UXTrainer/UXTrainer.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = UXTrainer/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks";
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = design.tyncherov.molti;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{app_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = UXTrainer/UXTrainer.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = UXTrainer/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks";
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = design.tyncherov.molti;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{widget_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tCODE_SIGN_ENTITLEMENTS = UXTrainerWidget/UXTrainerWidget.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = UXTrainerWidget/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks";
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = design.tyncherov.molti.widget;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSKIP_INSTALL = YES;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{widget_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tCODE_SIGN_ENTITLEMENTS = UXTrainerWidget/UXTrainerWidget.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = UXTrainerWidget/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks";
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = design.tyncherov.molti.widget;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSKIP_INSTALL = YES;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{proj_cfg_list} /* Build configuration list for PBXProject "UXTrainer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{proj_debug} /* Debug */,
\t\t\t\t{proj_release} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{app_cfg_list} /* Build configuration list for PBXNativeTarget "UXTrainer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{app_debug} /* Debug */,
\t\t\t\t{app_release} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{widget_cfg_list} /* Build configuration list for PBXNativeTarget "UXTrainerWidget" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{widget_debug} /* Debug */,
\t\t\t\t{widget_release} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */

/* Begin XCLocalSwiftPackageReference section */
\t\t{pkg_ref} /* XCLocalSwiftPackageReference "Packages/UXTrainerCore" */ = {{
\t\t\tisa = XCLocalSwiftPackageReference;
\t\t\trelativePath = Packages/UXTrainerCore;
\t\t}};
/* End XCLocalSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
\t\t{pkg_prod_app} /* UXTrainerCore */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {pkg_ref} /* XCLocalSwiftPackageReference "Packages/UXTrainerCore" */;
\t\t\tproductName = UXTrainerCore;
\t\t}};
\t\t{pkg_prod_widget} /* UXTrainerCore */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {pkg_ref} /* XCLocalSwiftPackageReference "Packages/UXTrainerCore" */;
\t\t\tproductName = UXTrainerCore;
\t\t}};
/* End XCSwiftPackageProductDependency section */
\t}};
\trootObject = {root_obj} /* Project object */;
}}
"""
    (PROJ_DIR / "project.pbxproj").write_text(pbx, encoding="utf-8")

    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target}"
               BuildableName = "UXTrainer.app"
               BlueprintName = "UXTrainer"
               ReferencedContainer = "container:UXTrainer.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target}"
            BuildableName = "UXTrainer.app"
            BlueprintName = "UXTrainer"
            ReferencedContainer = "container:UXTrainer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (SCHEMES_DIR / "UXTrainer.xcscheme").write_text(scheme, encoding="utf-8")
    print("Generated UXTrainer.xcodeproj successfully.")


if __name__ == "__main__":
    generate()

"""checks that the ipa has what sidestore and ios need to load the keyboard"""
import plistlib
import struct
import sys
import zipfile


def problems(path):
    with zipfile.ZipFile(path) as ipa:
        names = set(ipa.namelist())
        app = "Payload/NumberBar.app/"
        ext = app + "PlugIns/Keyboard.appex/"
        found = []

        plists = {}
        for folder in (app, ext):
            if folder + "Info.plist" not in names:
                return [f"{folder}Info.plist is missing"]
            info = plists[folder] = plistlib.loads(ipa.read(folder + "Info.plist"))
            binary = folder + info["CFBundleExecutable"]
            if binary not in names:
                found.append(f"{binary} is missing")
                continue
            # 64-bit mach-o, arm64
            magic, cpu = struct.unpack("<II", ipa.read(binary)[:8])
            if (magic, cpu) != (0xFEEDFACF, 0x0100000C):
                found.append(f"{binary} is not an arm64 build")
            if "iPhoneOS" not in info.get("CFBundleSupportedPlatforms", []):
                found.append(f"{folder} is not built for iphone")

        app_info, ext_info = plists[app], plists[ext]
        if not ext_info["CFBundleIdentifier"].startswith(app_info["CFBundleIdentifier"] + "."):
            found.append("the keyboard id has to start with the app id")
        extension = ext_info.get("NSExtension", {})
        if extension.get("NSExtensionPointIdentifier") != "com.apple.keyboard-service":
            found.append("the extension is not a keyboard")
        if extension.get("NSExtensionPrincipalClass") != "Keyboard.KeyboardViewController":
            found.append("the keyboard class name is wrong")
        if extension.get("NSExtensionAttributes", {}).get("RequestsOpenAccess") is not False:
            found.append("the keyboard should not ask for full access")
        if not app_info.get("CFBundleIcons"):
            found.append("the app icon is missing")
        return found


if __name__ == "__main__":
    result = problems(sys.argv[1])
    for problem in result:
        print(f"::error::{problem}")
    print("ipa ok" if not result else "ipa has problems")
    sys.exit(bool(result))

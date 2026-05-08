import json
import os
from datetime import datetime
import sys

def update_releases(version, apk_filename, aab_filename, appimage_filename, zip_filename, json_path='data/releases.json'):
    if not os.path.exists(json_path):
        data = {"releases": []}
    else:
        with open(json_path, 'r') as f:
            data = json.load(f)

    # Prepend version to filenames for the JSON paths, only if they are not 'None' or empty
    artifacts = {}
    if apk_filename and apk_filename.lower() != 'none':
        artifacts["android_apk"] = f"{version}/{apk_filename}"
    if aab_filename and aab_filename.lower() != 'none':
        artifacts["android_aab"] = f"{version}/{aab_filename}"
    if appimage_filename and appimage_filename.lower() != 'none':
        artifacts["linux_appimage"] = f"{version}/{appimage_filename}"
    if zip_filename and zip_filename.lower() != 'none':
        artifacts["linux_zip"] = f"{version}/{zip_filename}"

    # Check if version already exists
    for release in data['releases']:
        if release['version'] == version:
            print(f"Version {version} already exists. Updating links.")
            release['date'] = datetime.now().strftime("%Y-%m-%d")
            release['artifacts'] = artifacts
            break
    else:
        # Add new release
        new_release = {
            "version": version,
            "date": datetime.now().strftime("%Y-%m-%d"),
            "notes": f"Automated release for version {version}",
            "artifacts": artifacts
        }
        data['releases'].append(new_release)

    with open(json_path, 'w') as f:
        json.dump(data, f, indent=4)
    
    print(f"Successfully updated {json_path} for version {version}")

if __name__ == "__main__":
    if len(sys.argv) < 6:
        print("Usage: python update_releases.py <version> <apk> <aab> <appimage> <zip>")
        sys.exit(1)
    
    update_releases(sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5])

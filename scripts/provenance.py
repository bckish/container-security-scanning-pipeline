"""Create and validate unsigned local build evidence, not a signed attestation."""
import hashlib
import json
from pathlib import Path
import sys
import tarfile


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def verify(record, directory):
    if record.get("format") != "local-unsigned-build-evidence-v1" or set(record.get("artifacts", {})) != {"image.tar", "sbom.json"}:
        raise ValueError("unexpected build evidence format")
    for name in ("image.tar", "sbom.json"):
        if record["artifacts"][name] != digest(directory / name):
            raise ValueError(f"digest mismatch: {name}")


def main(directory, image_id):
    sbom = json.loads((directory / "sbom.json").read_text())
    assert sbom["artifacts"], "empty package inventory"
    with tarfile.open(directory / "image.tar") as archive:
        manifest = json.load(archive.extractfile("manifest.json"))
        assert len(manifest) == 1
        config = archive.extractfile(manifest[0]["Config"]).read()
    config_id = "sha256:" + hashlib.sha256(config).hexdigest()
    assert sbom["source"]["metadata"]["imageID"] == config_id
    record = {
        "format": "local-unsigned-build-evidence-v1",
        "dockerImageId": image_id,
        "platformConfigId": config_id,
        "scanner": sbom["descriptor"]["version"],
        "artifacts": {name: digest(directory / name) for name in ("image.tar", "sbom.json")},
        "source": {name: digest(Path(name)) for name in ("Dockerfile", "app.py")},
    }
    verify(record, directory)
    (directory / "provenance.json").write_text(json.dumps(record, indent=2) + "\n")
    altered = json.loads(json.dumps(record))
    altered["artifacts"]["sbom.json"] = "0" * 64
    try:
        verify(altered, directory)
    except ValueError:
        print(f"PASS: {len(sbom['artifacts'])} packages; mismatched digest rejected")
    else:
        raise AssertionError("digest mismatch accepted")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "verify":
        directory = Path(sys.argv[2])
        verify(json.loads((directory / "provenance.json").read_text()), directory)
    elif len(sys.argv) == 3:
        main(Path(sys.argv[1]), sys.argv[2])
    else:
        raise SystemExit("usage: provenance.py DIRECTORY IMAGE_ID | verify DIRECTORY")

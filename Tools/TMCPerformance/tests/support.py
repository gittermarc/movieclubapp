"""Synthetic protocol samples for Python tests only. Never used by the runner."""
import json
from pathlib import Path
import sys
import uuid

RUNNER = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNNER))
from samples import expected, REQUIRED


DEVICE = "ABCDEF01-2345-6789-ABCD-EF0123456789"
DEVICES = f"""
    Available destinations for the "filmfreaks" scheme:
    {{ platform:iOS, id:dvtdevice-DVTiPhonePlaceholder-iphoneos:placeholder, name:Any iOS Device }}
    {{ platform:iOS Simulator, arch:arm64, id:{DEVICE}, OS:26.0, name:iPhone Simulator }}
    {{ platform:iOS Simulator, arch:x86_64, id:{DEVICE}, OS:26.0, name:iPhone Simulator }}
    {{ platform:macOS, arch:arm64, id:ABCDEF012345678912345678910, name:My Mac }}
    {{ platform:iOS, arch:arm64, id:00008101-0123456789ABCDEF, name:Test }}
    Ineligible destinations for the "filmfreaks" scheme:
    {{ platform:iOS, id:00008101-0123456789ABCDEE, name:Disconnected }}
"""


def records(mode):
    for count, cache, optional, iteration in sorted(expected(mode)):
        calls = 16 if cache == "empty" else 0
        metrics = dict.fromkeys(REQUIRED, iteration)
        metrics.update(watched=count * 4 // 5, backlog=count // 5, members=6, statsMovies=count * 16 // 25,
                       castCalls=count // 25, castUpdated=0 if optional == "failure" else count // 25,
                       rssStartBytes=1572864, scrollHeightPoints=740,
                       optionalCalls=1, scrollGestures=6, imageSourceCalls=calls, metadataSourceCalls=calls,
                       imageRAMHits=0, warmImageRAMHits=16, warmImageSourceCalls=0, repeatedDiskMetadataSourceCalls=0)
        yield dict(schemaVersion=1, dataVersion=1, count=count, cache=cache, optional=optional,
                   iteration=iteration, mode=mode, device="Test1,1", os="iOS TEST", simulator=True,
                   metrics=metrics, sessionID=str(uuid.uuid4()), buildConfiguration="Debug")


def attach(folder, samples):
    folder.mkdir()
    entries = []
    for number, sample in enumerate(samples):
        name = f"object{number}.dat"
        (folder / name).write_text(json.dumps(sample))
        entries.append(dict(exportedFileName=name, suggestedHumanReadableName="TMC-Sample-Example.json"))
    (folder / "manifest.json").write_text(json.dumps([{"attachments": entries}]))


def project_at(root):
    for name in ("filmfreaks", "filmfreaksTests", "filmfreaksUITests"):
        (root / name).mkdir()
    (root / "filmfreaksUITests/ShellPerformanceUITests.swift").write_text("// Fixture")
    (root / "TMC-Deutsch.xctestplan").write_text("Lokal")
    pbx = root / "filmfreaks.xcodeproj"
    schemes = pbx / "xcshareddata/xcschemes"
    schemes.mkdir(parents=True)
    (pbx / "project.pbxproj").write_text("fixture")
    (schemes / "filmfreaks.xcscheme").write_text("""
        <Scheme><TestAction buildConfiguration="Debug"><TestPlans>
          <TestPlanReference reference="container:TMC-Deutsch.xctestplan"/>
        </TestPlans></TestAction>
        <BuildableReference BlueprintName="filmfreaksUITests" BlueprintIdentifier="123456789012345678901234"
            ReferencedContainer="container:filmfreaks.xcodeproj"/>
        <BuildableReference BlueprintName="filmfreaks" BlueprintIdentifier="223456789012345678901234"
            ReferencedContainer="container:filmfreaks.xcodeproj"/>
        </Scheme>""")

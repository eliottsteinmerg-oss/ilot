"""Fabrique le raccourci « Ilot », qui ouvre les apps que l'app Îlot n'a pas le droit d'ouvrir."""
import plistlib, uuid
u = lambda s: str(uuid.uuid5(uuid.NAMESPACE_URL, "ilot/" + s)).upper()
A = "is.workflow.actions."
actions = []
def add(name, **p): actions.append({"WFWorkflowActionIdentifier": A + name, "WFWorkflowActionParameters": p})
def token(value): return {"Value": {"string": "\ufffc", "attachmentsByRange": {"{0, 1}": value}}, "WFSerializationType": "WFTextTokenString"}
choice = {"Type": "ActionOutput", "OutputName": "Text", "OutputUUID": u("text")}
add("gettext", UUID=u("text"), WFTextActionText=token({"Type": "ExtensionInput"}))
def when(text, condition, body):
    group = u("if " + text)
    add("conditional", GroupingIdentifier=group, WFControlFlowMode=0, WFCondition=condition, WFConditionalActionString=text,
        WFInput={"Type": "Variable", "Variable": {"Value": choice, "WFSerializationType": "WFTextTokenAttachment"}})
    body()
    add("conditional", GroupingIdentifier=group, WFControlFlowMode=2, UUID=u("end " + text))
IS, CONTAINS = 4, 99
apps = [("com.apple.camera", "Camera", ["Appareil photo", "Camera"]),
        ("com.apple.calculator", "Calculator", ["Calculette", "Calculator"]),
        ("com.apple.mobilephone", "Phone", ["Téléphone", "Phone"]),
        ("com.apple.MobileSMS", "Messages", ["Messages"]),
        ("com.apple.facetime", "FaceTime", ["FaceTime"])]
for bundle, name, words in apps:
    for word in words:
        when(word, IS, lambda: add("openapp", WFAppIdentifier=bundle,
             WFSelectedApp={"BundleIdentifier": bundle, "Name": name, "TeamIdentifier": "0000000000"}))
for word in ["Lampe torche", "Flashlight"]:
    when(word + " 0", IS, lambda: add("flashlight", WFFlashlightSetting="Off"))
    for level in (25, 50, 75, 100):
        when(f"{word} {level}", IS, lambda: add("flashlight", WFFlashlightSetting="On", WFFlashlightLevel=level / 100))
when(":", CONTAINS, lambda: add("openurl", WFInput=token(choice)))
out = {"WFWorkflowActions": actions, "WFWorkflowClientVersion": "2700.0.4", "WFWorkflowMinimumClientVersion": 900,
       "WFWorkflowMinimumClientVersionString": "900", "WFWorkflowHasOutputFallback": False, "WFWorkflowHasShortcutInputVariables": True,
       "WFWorkflowIcon": {"WFWorkflowIconStartColor": 463140863, "WFWorkflowIconGlyphNumber": 59511},
       "WFWorkflowImportQuestions": [], "WFWorkflowInputContentItemClasses": ["WFStringContentItem", "WFURLContentItem"],
       "WFWorkflowOutputContentItemClasses": [], "WFQuickActionSurfaces": [], "WFWorkflowTypes": []}
plistlib.dump(out, open("raccourci/Ilot-a-signer.shortcut", "wb"))
print(len(actions), "actions")

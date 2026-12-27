using UnrealBuildTool;
public class KaptanMecitEditorTarget : TargetRules
{
	public KaptanMecitEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("KaptanMecit");
	}
}

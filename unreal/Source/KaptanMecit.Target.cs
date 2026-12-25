using UnrealBuildTool;
public class KaptanMecitTarget : TargetRules
{
	public KaptanMecitTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("KaptanMecit");
	}
}

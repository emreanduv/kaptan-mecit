using UnrealBuildTool;
public class KaptanMecit : ModuleRules
{
	public KaptanMecit(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "InputCore", "Json", "SlateCore", "Slate" });
	}
}

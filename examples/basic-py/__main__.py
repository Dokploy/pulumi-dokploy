import pulumi
import dokploy_pulumi as dokploy

prefix = pulumi.Config().get("prefix") or "pulumi-example"

project = dokploy.Project(
    "project",
    name=f"{prefix}-project",
    description="Managed by Pulumi",
    env={"FEATURE_FLAG": "on"},
)

staging = dokploy.Environment(
    "staging",
    project_id=project.id,
    name=f"{prefix}-staging",
    env={"UPSTREAM": "${{project.FEATURE_FLAG}}"},
)

org = dokploy.get_organization_output()

pulumi.export("project_id", project.id)
pulumi.export("default_environment_id", project.default_environment_id)
pulumi.export("environment_id", staging.id)
pulumi.export("organization_id", org.id)
pulumi.export("organization_name", org.name)

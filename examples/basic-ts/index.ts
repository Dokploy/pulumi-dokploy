import * as pulumi from "@pulumi/pulumi";
import * as dokploy from "@dokploy/pulumi";

const prefix = new pulumi.Config().get("prefix") ?? "pulumi-example";

const project = new dokploy.Project("project", {
    name: `${prefix}-project`,
    description: "Managed by Pulumi",
    env: { FEATURE_FLAG: "on" },
});

const staging = new dokploy.Environment("staging", {
    projectId: project.id,
    name: `${prefix}-staging`,
    env: { UPSTREAM: "${{project.FEATURE_FLAG}}" },
});

const org = dokploy.getOrganizationOutput();

export const projectId = project.id;
export const defaultEnvironmentId = project.defaultEnvironmentId;
export const environmentId = staging.id;
export const organizationId = org.id;
export const organizationName = org.name;

---
Task 3 — IAM Users, Groups, and Cross-Account Roles

Account A (000000000000)

group1 — engine, ci Programmatic access only. No console login, no password. Access keys only. Broad AWS permissions but every console-related action (CreateLoginProfile, signin:*, MFA enrollment) is explicitly denied.

group2 — alice, bob Full access — console + CLI both. AdministratorAccess attached to the group. Login profiles created with a temporary password, reset required on first login.

roleA — Admin minus IAM

AdministratorAccess attached as a base, then a separate inline policy explicitly denies iam:* and sts:AssumeRole. Since a Deny always beats an Allow in AWS, IAM actions are completely blocked regardless of what the managed policy says.

roleB — Cross-account stepping stone

Only one permission: sts:AssumeRole on roleC in Account B. Nothing else. Trusted by engine and ci specifically — not the whole account root.

Account B (111111111111)

roleC — S3 access, locked to roleB only

Trust policy lists arn:aws:iam::000000000000:role/roleB — the exact ARN, not the account root. This matters because trusting the root would let any principal in Account A with sts:AssumeRole permissions reach this role. Trusting the specific ARN means Account B enforces its own boundary regardless of what Account A does.

Permissions: full access to my-protected-app-data-bucket only. A bucket policy adds a second layer — denies everyone except roleC at the resource level too.

Q1 — Would you use IAM users + access keys for engine and ci in production?

No. For engine — use an instance profile, task role, or IRSA depending on where it runs. The SDK picks up credentials automatically, nothing to store or rotate. For ci — use OIDC federation. The pipeline gets a short-lived token per job that expires when the job ends. No secrets sitting in environment variables, no rotation needed.

Q2 — Why trust roleB's ARN and not the Account A root?

Trusting the root means Account B is saying "I'll let Account A decide who gets in." Any admin or automation role in Account A with sts:AssumeRole on * would reach roleC. Trusting the specific ARN means even an Account A admin can't get in — their ARN doesn't match roleB's ARN, full stop. Account B keeps control of its own boundary.

---
Task 4 — Least-Privilege CI Policy

Three things the CI pipeline actually needs to do, and nothing else.

1. Push to ECR

"ecr:GetAuthorizationToken"              
"ecr:BatchCheckLayerAvailability"      
"ecr:InitiateLayerUpload"             
"ecr:UploadLayerPart"                
"ecr:CompleteLayerUpload"           
"ecr:PutImage"                     

All scoped to arn:aws:ecr:ap-south-1:000000000000:repository/my-app — no other repo.

2. Deploy to ECS

"ecs:RegisterTaskDefinition"            
"ecs:UpdateService"                  
"ecs:DescribeServices"                   
"iam:PassRole"                        

UpdateService scoped to the one specific service ARN. PassRole conditioned to ecs-tasks.amazonaws.com only — can't be used to pass roles to anything else.

3. Read the S3 artifacts bucket

"s3:GetObject"                          
"s3:ListBucket"                         
"s3:GetBucketLocation"                  

Scoped to arn:aws:s3:::my-app-build-artifacts only.

What I left out and why

    ecr:DeleteRepository, ecr:BatchDeleteImage — CI pushes images, it doesn't clean them up. That's a separate lifecycle job.
    ecr:CreateRepository — repos are created by Terraform, not by the pipeline.
    ecs:DeleteService, ecs:StopTask, ecs:RunTask — a broken pipeline shouldn't be able to tear down or bypass the service it's deploying to.
    s3:PutObject, s3:DeleteObject — CI reads artifacts from this bucket, it doesn't write them. A separate role handles that.
    iam:* beyond the one scoped PassRole — no pipeline should be touching IAM.
    Resource: "*" everywhere — only used on the two actions where AWS literally forces it. Everything else is locked to a specific ARN.
---

Task 5 — Bug Fix

There were two bugs in the snippet.

Bug 1 — Trust Policy: wrong principal type
# Broken
identifiers = ["arn:aws:iam::000000000000:user/roleB"]
# Fixed
identifiers = ["arn:aws:iam::000000000000:role/roleB"]
roleB is a role, not a user. I had user/ in the ARN where it should be role/. AWS does an exact match on the full ARN — since the types differ, the trust policy never matches the actual caller and every assume attempt gets denied straight away.

Bug 2 — Permissions Policy: Version string split across two lines
# Broken
Version = "2012-10-
17"
# Fixed
Version = "2012-10-17"
The version string was broken mid-way across two lines. HCL doesn't allow that — the file won't even parse. And even if it did, "2012-10-" isn't a valid IAM policy version, so AWS would reject the policy with a MalformedPolicyDocument error. The role would get created but with no permissions attached.
---



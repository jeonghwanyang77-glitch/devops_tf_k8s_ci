# ───────────────────────────
# 우선순위 설정 변수 값
# ───────────────────────────
aws_region   = "ap-southeast-1"
environment  = "dev"
project_name = "ai-cp2-08-eks-auto"

# OIDC 관련
github_owner_id         = "360463086"              # 보안유지
github_ci_repository_id = "1488083503"             # 보안유지
github_owner            = "jeonghwanyang77-glitch" # 깃 소유주
github_ci_repository    = "devops_tf_k8s_ci"       # 저장소명
github_ci_branch        = "main"                   # 대상 브런치
# 발급한 값을 상태 관리 1회 발급 이후 발급 요청하면 오류가능(공급자)
create_github_oidc_provider = true                 # 1회 발급되면 false로 수정함
enable_github_actions_ci    = true
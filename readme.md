# 목표
- CI 구성
```
- 소스 변경 > push/PR > Github Actions 작동
- 이미지 생성 => 인증(OIDC) => AWS ECR
----
- 테라폼을 통해 인프라 구성 완료되어야 함
```
- 기존 인프라에 CI/CD를 연계하여 devops 적용

# CI Workflow
```
개발자 개발 > push/PR (단위 구성 : 기능, Task, ...)
                ↓
           Github Actions
              L Terraform fmt/validate/apply

              L web doecker 이미지 빌드
              L web /health 테스트
              L was python 문법 검사 <- 단위테스트처럼 점검
              L was doecker 이미지 빌드
              L was /health 테스트

              L Github OIDC방식으로 AWS 임시 인증 발급 (pem x) -> CI끝나면 소멸

              L web 이미지 ECR Push -> 태그변경 -> 상태변화 -> CD작동 트리거
              L was 이미지 ECR Push -> 태그변경 -> 상태변화 -> CD작동 트리거
              
              L ecr 이미지 등록 최종 확인
```
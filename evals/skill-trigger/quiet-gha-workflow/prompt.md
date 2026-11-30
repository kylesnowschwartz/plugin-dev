---
name: quiet-gha-workflow
max_turns: 3
timeout_seconds: 180
---

my GitHub Actions workflow skips the deploy job on tags, here's the if condition: if: github.ref == 'refs/heads/main'

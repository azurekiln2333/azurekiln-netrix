# Implementation Plan

1. Commit the completed task artifacts and curated frontend context.
2. Implement the state store and focused service tests. Verify formatting and
   pure tests, then commit `feat: persist tool favorites and recent history`.
3. Implement the app shell, bottom navigation, dense horizontal compact rows,
   settings, tool-page favorite action, and widget tests. Verify serially, then
   commit `feat: add toolbox navigation and compact rows`.
4. Expand pure helpers and the registry to at least 50 entries, add registry
   and service tests, verify serially, then commit `feat: expand network tool
   coverage`.
5. Run the full frontend quality pass, inspect the diff for user-owned files,
   run the OHOS link check and Hvigor sync, and commit only any small fixes as
   separate conventional commits.
6. Stop repository-started Flutter/Dart processes after verification and report
   exact commands and outcomes.

## Commit Rule

The supervisor owns commits. Subagents must not commit, push, merge, or stage
unrelated files. Every coherent source change is committed before the next
source change begins.

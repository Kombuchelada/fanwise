# How this was built

I built Fanwise by directing AI agents. I didn't write the code by hand. Claude Code, run inside [T3 Code](https://github.com/pingdotgg/t3code), wrote the Swift, the C, the tests and the scripts. Every commit after the initial one, other than merges, carries a `Co-Authored-By: Claude` line, and every PR ends with "Generated with Claude Code".

My part is the rest: deciding what the app should do, finding where it falls short, checking the evidence, and deciding what ships.

## What I do

- **Set the requirements and the trade-offs.** Each PR states what it costs, and I decide whether that's acceptable before merging. Examples:
  - Fans run past macOS's listed maximum on the 16-inch MacBook Pro, but stop at 7,600 rpm rather than the measured 7,797, so both fans can hold their targets ([#6](stories/top-speed.md)).
  - With no temperature reading, the fans hold their last speed for up to 10 seconds before failing safe, rather than going to full speed at once ([#7](stories/dark-wake-fan-surge.md)).
  - When something else changes the fans, the helper waits four seconds before taking them back, so Siri keeps its quiet. Another fan app running alongside would then win four seconds out of every five ([#5](stories/siri-quiets-the-fans.md)).
- **Find the bugs.** Most bugs fixed so far showed up in use on my 2019 16-inch MacBook Pro, such as fans stuck at minimum at 100 °C after Siri opened and fans roaring overnight on every dark wake.
- **Require evidence from the hardware.** Unit tests cover FanKit's logic, but several of the bugs depended on how macOS and the SMC behave. So fixes are also checked on the Mac itself:
  - `pmset -g log` to line symptoms up with sleep and wake.
  - `fanctl watch`, a timestamped log of temperatures and fan mode, target and speed that keeps running across sleep.
  - `fanctl top-speed`, which steps each fan up until it stops speeding up.
  - Kernel traces of the helper's SMC calls.
  - Scripts that drive the installed helper (`check-multi-client.sh`, `check-siri-override.sh`). Each must go red against the old helper before it goes green against the new one.
- **Review and merge.** Since 1.0, every change has landed as a PR that I review and merge.

## The process the agents run under

```mermaid
flowchart TD
    issue["GitHub issue<br/>request, findings, acceptance criteria,<br/>testing decisions, out of scope"]
    orch{{"Orchestrator agent<br/>breaks the issue into tickets"}}
    impl[["Implementer agents<br/>test-first, each in its own git worktree"]]
    review(["Code review agent"])
    audit(["Test audit agent"])
    pr[/"Pull request"/]
    me(("I review<br/>and merge"))

    issue --> orch --> impl
    impl --> review & audit
    review -- "findings" --> impl
    audit -- "findings" --> impl
    review & audit --> pr --> me
```

1. **An issue.** Each change starts as a GitHub issue: my request in my own words, what the agent found in the code, acceptance criteria, the testing decisions we agreed on, and what's out of scope. Issues [#8](https://github.com/Kombuchelada/fanwise/issues/8) to [#12](https://github.com/Kombuchelada/fanwise/issues/12) are live examples.
2. **Tickets.** An orchestrator agent breaks the issue into tickets and hands each to an implementer agent.
3. **Test-first, in isolation.** Each implementer works test-first in its own git worktree, so parallel work doesn't collide.
4. **Independent review.** Separate agents review the code and audit the tests.
5. **A PR.** The result lands as a PR, which I review and merge.

## The test gate

A test has to earn its place. It must protect a real contract, and it must fail without the fix. The commit message records the reasoning. From [31d118b](https://github.com/Kombuchelada/fanwise/commit/31d118b), the dark-wake fix:

> Test gate: briefMissingReadingsHoldTheSpeedThenFailSafe protects the missing-reading contract (hold, then full speed, then resume); it goes red when a missing reading means full speed at once, the old behavior, and when the hold never ends. noReadingYetFailsSafeAtOnce keeps the fail-safe for a Mac with no readable sensor. Nothing covered missing readings before; the fail-safe lived untested in FanService. No seams: both drive CurveController.update, the call the helper makes.

Earlier commits, before changes started as issues, already recorded the same four questions: the contract, the regression that turns the test red, why existing tests miss it, and whether the test needs a seam in production code ([708302e](https://github.com/Kombuchelada/fanwise/commit/708302e), [69b7c5a](https://github.com/Kombuchelada/fanwise/commit/69b7c5a), [ea1a755](https://github.com/Kombuchelada/fanwise/commit/ea1a755)).

## Saying what wasn't tested

PRs list what wasn't checked, so I know what I'm merging:

- The installer's Apple silicon refusal: no Apple silicon Mac to test on ([#4](https://github.com/Kombuchelada/fanwise/pull/4)).
- A real second macOS user; the console-user priority is covered by unit tests only ([#2](https://github.com/Kombuchelada/fanwise/pull/2)).
- The 90 °C path that skips the Siri pause ([#5](https://github.com/Kombuchelada/fanwise/pull/5)).
- Temperatures and noise under load on the retuned curves ([#6](https://github.com/Kombuchelada/fanwise/pull/6)).
- Why the fans once stayed fast after a full wake ([#7](https://github.com/Kombuchelada/fanwise/pull/7)). It was [probably the clock](stories/when-the-clock-goes-backwards.md), found two weeks later ([#35](https://github.com/Kombuchelada/fanwise/pull/35)).

## Engineering stories

- [When a Mac's clock goes backwards, the fans go to full speed](stories/when-the-clock-goes-backwards.md) (#35)
- [Fans surging on every dark wake](stories/dark-wake-fan-surge.md) (#7)
- [Measuring the fans' true top speed](stories/top-speed.md) (#6)
- [Siri quieting the fans, and the helper never restoring them](stories/siri-quiets-the-fans.md) (#5)
- [One user's app quitting dropped another user's curve](stories/multi-user.md) (#2)
- [Signed, notarized releases and an installer](stories/signed-releases.md) (#1, #4)

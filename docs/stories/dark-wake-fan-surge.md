# Fans surging on every dark wake

Fixed in [#7](https://github.com/Kombuchelada/fanwise/pull/7), released in 1.1.1.

## Symptom

Overnight, with the lid open and the screen locked, the fans kept roaring to full speed for a few seconds at a time. Nobody was using the Mac.

## Investigation

The power log (`pmset -g log`) showed the Mac was not awake all night. It was asleep and dark-waking every few minutes, from 19:20 to 20:58 ET on 5 December.

To see what happens to the fans across a wake, the first commit of the fix added `fanctl watch` ([4cd122a](https://github.com/Kombuchelada/fanwise/commit/4cd122a)). Every half second it prints the raw temperatures and each fan's mode, target, speed, minimum and status, and it marks gaps such as sleep.

## Evidence

`fanctl watch` running through a sleep test caught the moment of a wake:

```text
13:21:59.150  cpu=-127 gpu=-127 | F0 Md=0 Tg=0    | F1 Md=0 Tg=0
13:21:59.718  cpu=35   gpu=45   | F0 Md=1 Tg=7600 | F1 Md=1 Tg=7040   ← helper's fail-safe
13:22:00.235  cpu=35   gpu=45   | F0 Md=1 Tg=2269 | F1 Md=1 Tg=2101
```

For a moment after the wake, every temperature sensor reads −127 °C, and the SMC drops both fans to automatic (`Md=0`) with a zero target. The helper's tick in that gap forces both fans to their top speeds, 7,600 and 7,040 rpm. On its next tick the readings are back and the fans return to the curve.

## Root cause

FanKit ignores sensor values outside 5–125 °C, so −127 °C counts as no reading. The helper treated any missing reading as a reason to fail safe at full speed, and held it until readings came back. Full speed on this Mac is 7,600 rpm, above macOS's own 5,297 rpm maximum (see [top speeds](top-speed.md)). So every wake, dark wakes included, ran the fans at top speed.

## Fix

The fail-safe stays, but a short gap no longer triggers it ([31d118b](https://github.com/Kombuchelada/fanwise/commit/31d118b)):

- `CurveController.update` takes an optional temperature. With no temperature, it holds its last speed for up to 10 seconds, then fails safe to full speed as before.
- If there has never been a reading, it fails safe at once. A Mac with no readable sensor still runs its fans at full speed.
- `FanService` passes missing readings through instead of handling them itself. For the [Siri pause](siri-quiets-the-fans.md), a missing reading counts as "too hot to wait" only once the controller is failing safe.
- The helper logs when the fail-safe starts.
- Helper version 7, so the app reinstalls the helper.

The trade-off: for up to 10 seconds with no reading, the fans keep their last speed rather than going to full speed.

## Test

`briefMissingReadingsHoldTheSpeedThenFailSafe` covers the contract: hold, then full speed, then resume when readings return. It fails against the old behavior, where a missing reading meant full speed at once, and it fails if the hold never ends. `noReadingYetFailsSafeAtOnce` keeps the fail-safe for a Mac with no readable sensor.

Before this change, nothing tested missing readings; the fail-safe lived untested in `FanService`. Both tests call `CurveController.update`, the same call the helper makes, with no test-only hooks. All 19 tests in `scripts/test.sh` pass.

## The clock running backwards

This part has [its own story](when-the-clock-goes-backwards.md), written for a wider audience.

That fix left one thing unexplained. After the full wake that night, the fans stayed fast at a low temperature until the curve was switched to Automatic and back, though every tick saw them forced and on target.

On 22 December it happened again: full speed for a few seconds at every hourly dark wake, lid closed, then without stopping once the Mac was awake. The fans were forced to 7,600 and 7,040 rpm at 40 °C on the Performance curve, with no fail-safe in the helper's log. So the helper itself was asking for full speed.

The power log had the reason. On four dark wakes the previous day the clock ran ahead, and macOS set it back seconds later:

```text
21:44:52 DarkWake  DarkWake from Deep Idle … -1286 secs
21:23:26 Sleep     Entering Sleep state …
```

`ControlLoop` measured the time between ticks with that clock. It capped long gaps at 5 seconds but let negative ones through. Slowing down subtracts `rampDown × interval` from the speed, so an interval of about −1,290 seconds added about 38 to a speed that should never pass 1. The speed then fell by 0.03 for each second awake, and the fans stayed at full speed until it was back under 1. Dark wakes last about 10 seconds, so that took all night and more.

Restarting the app, which gives the helper a fresh controller, dropped the fans from 7,600 to 2,269 rpm at the same 42 °C. The earlier night's cure, switching the curve, does the same, so this is probably what happened then too; its power log is gone.

The interval is now never negative ([#35](https://github.com/Kombuchelada/fanwise/pull/35), released in 1.3.1). `clockSetBackLeavesTheFansOnTheCurve` sets the clock back between ticks and checks that the fans keep following the curve.

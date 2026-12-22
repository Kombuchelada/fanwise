# When a Mac's clock goes backwards, the fans go to full speed

*22 December 2026*

A MacBook Pro was asleep on a shelf with its lid closed. About once an hour through the night, its fans roared to full speed for a few seconds, then stopped. In the morning, lid open, they ran at full speed without stopping. The processor was at 40 °C, which is cool.

The cause was the clock. For a moment, as far as Fanwise could tell, time had run backwards by 21 minutes.

## Why a fan app watches the clock

Fanwise doesn't care what time it is. It cares how much time has passed.

If fans jumped to a new speed at every change in temperature, they would surge up and down all day. So Fanwise eases them. On the Performance curve, they slow down by at most 3% per second. Fanwise checks about once a second, and at each check it works out:

> new speed = old speed − (3% × seconds since the last check)

It got the seconds by reading the clock and subtracting the previous reading. That's fine as long as the clock only moves forward.

## Why the clock moved back

It had moved too far forward first.

A sleeping Mac wakes itself now and then for background work. This is its log from one of those sleeps, the evening before:

| Real time | What happened |
|---|---|
| 9:19:04 PM | The Mac goes to sleep, with an alarm set to wake it in 244 seconds |
| about 9:23:08 PM | The alarm wakes it, and its clock reads 9:44:51 |
| about 9:23:19 PM | The clock is right again |

It slept for about four minutes, and its clock moved on by nearly 26. A few seconds later the clock was put right, which meant going back about 21 minutes. The same thing happened on three other wakes that day, by 29, 31 and 60 minutes.

A computer can get this wrong because its main clock counts ticks while the machine is running. Most of the machine is off during sleep, so on waking, macOS has to work out how long it was asleep and move the clock on to match. A small battery-powered clock keeps running throughout, and macOS also checks the time over the internet, so a bad answer doesn't last.

Why the first answer was so far off, the log doesn't say. All four came from the lighter sleep the log calls Deep Idle, but that's a pattern, not an explanation. Fanwise only reads the clock, so it didn't cause it.

## Subtracting a negative

Put both kinds of check through the sum above:

| | Seconds since the last check | Effect on the speed |
|---|---|---|
| A normal check | 1 | down 3% |
| The clock goes back 21 minutes | about −1,290 | **up about 3,900%** |

Taking away a negative number adds. "Slow down a little" became "speed up enormously".

The fans can't go past 100%, but Fanwise remembered the figure near 3,900% and brought it down by only 3% per second. Until it was back under 100%, the fans stayed at full speed, whatever the temperature.

That takes about 21 minutes with the Mac awake. Asleep on the shelf, it woke for only about 10 seconds an hour. So at each hourly wake the fans picked up where they had left off, at full speed, and the figure barely moved all night.

## Finding it

The first suspect was an [older bug](dark-wake-fan-surge.md) with the same symptom: full speed whenever the temperature sensors read nothing for a moment after a wake. But Fanwise logs when that happens, and it hadn't.

Two readings narrowed it down. The processor was cool while the fans ran flat out, and Fanwise itself was asking for that speed. Then the Mac's power log showed a wake lasting **−1,286 seconds**.

Restarting Fanwise, which makes it forget the remembered speed, settled it. The left fan dropped from 7,600 to 2,269 rpm at the same temperature.

## The fix

The code already expected too much time to pass. After a long sleep, it counted any gap as 5 seconds at most. Nobody had thought about too little. The fix, [released in 1.3.1](https://github.com/Kombuchelada/fanwise/pull/35), counts a negative gap as zero, so the speed stays where it is for one check and then carries on as normal:

```swift
let interval = lastTick.map {
    now.timeIntervalSince($0).clamped(to: 0...5)
} ?? Self.tickInterval
```

A new test sets the clock back 1,290 seconds between two checks. Without the fix, the fans go to full speed and stay there.

The usual advice is to measure elapsed time with a monotonic clock, one that never goes backwards, and it's good advice. The gap would still have needed its 5-second limit, because after a sleep even a correct clock reports a long one. Limiting both ends covers both problems in one place.

What hasn't been tested is the fixed version on a real Mac through a real clock jump. They can't be made to happen on demand.

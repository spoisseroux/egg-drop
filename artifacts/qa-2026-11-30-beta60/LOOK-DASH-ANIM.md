# Look: Dash pets that feel alive (beta 60 row 3, Fable)

**Problem.** `DashPose.podium` hops once or twice, then stands frozen for most of every 3 s; 4th gets one hop and a head wag. The line-up (`Pose.step`, not running) is dead still.

**Rule.** Never a frame at rest, never sad: every place wears "joy", head up, no slump. Studs are x k (pet size).

**Base layer, always on (results, picker, line-up).** Breath: `careBodyLower` 0 to .05, 1.1 s sine. Sway: `careHeadRoll` ±4°, 2.2 s. Every hop: crouch .08 for .1 s before, `boopSquash` 1 to 0 over .18 s (ease-out) on landing.

**Results, looping until the sheet closes.**
- **1st:** jump-spin: lift 1.4, `yaw` 0 to 360° in .55 s (ease in-out), hands up (`careHand` .12), then two quick hops (.6, .3 s each). Every 2.4 s. Confetti plus a burst on each spin landing.
- **2nd, 3rd:** hop .9 (.42 s), then a wave: `careHand` .1 with head roll ±8°, three beats in .9 s. Loop 2.2 s.
- **4th and later:** two bounces .5 (.36 s each), then the "good try" wiggle: `yaw` ±12° against head roll ±8°, 1 s, hands up on the last beat. Loop 2.4 s. A 6-piece confetti puff on the first landing.

**Joining.**
- **Picker (`Pose.treadmill`):** keep the run; every 4 s a look to camera (`careHeadPitch` -6°) and a hop .4. Picking a tile: one hop .7, hands up.
- **Line-up / gather:** base layer plus hops .18 every .5 s, each lane offset .12 s so they never sync. A pet that just joined: one hop .8 with a spin. On "1": crouch .1, ready.

**Reduced Motion.** No lifts, spins or yaw. Breath and ±3° sway only, joy face, hands held up for 1st to 3rd. Standing, not sitting.

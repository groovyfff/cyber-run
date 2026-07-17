# Mobile QA Report

The Web build accepts directional swipes on the gameplay canvas and provides a touch Pause control. UI touch starts are excluded from gameplay gesture handling. Touch test results at 821x462: left 1→0, right 0→1, jump Y 1.69, slide true, pause `PAUSED`, resume `RUNNING`, page errors 0. Portrait 450x800 showed the rotation prompt.

The complete requested size matrix, physical-device safe areas, multi-touch stress, and focus-loss recovery were not fully executed, so mobile QA remains partial.

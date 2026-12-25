# Pregnancy Watch Face

A Garmin Connect IQ watch face for pregnancy. It shows the current week of pregnancy,
the baby's size compared with a fruit or vegetable, and the days left until the due date.
After the birth it turns into a baby watch face that shows the child's age.

![The elements of the watch face: trimester ring, today, baby's size, length and weight, time and alarm, current week, days to go and three fields. After the birth: baby mode. Below: illustrations from week 4 to week 40.](store/upload/Hero_1440x720.png)

<p align="center">
  <img src="docs/screenshots/third-trimester.png" width="260" alt="30 weeks and 4 days, third trimester">
  <img src="docs/screenshots/second-trimester.png" width="260" alt="19 weeks and 3 days, second trimester">
  <img src="docs/screenshots/baby-mode.png" width="260" alt="Baby mode after the birth">
</p>

## Features

- **Trimester ring** around the edge: the 40 weeks as a circle that grows a little every day.
  Rose, violet and sky blue stand for the three trimesters. A white dot shows today, and the time
  still to come is shown in darker shades of the same colors.
  The ring fills up in one second each time the watch wakes.
- **Week of pregnancy** in large type, in completed weeks and days: `30+4`. Next to it is "weeks" or,
  if you count started weeks, "week 31". Below is the countdown to the due date
  ("66 days to go", "Due date is today!", "2 days overdue").
- **Size comparison**: one illustration per week (from a poppy seed to a watermelon),
  with the baby's length and weight below.
  The illustrations share one style: clear shapes in three tones, separated by black gaps like the ring.
  They only use the 64 colors of the MIP displays, so they show there without grain.
- **Baby mode** after the birth: the baby's name in large type, with the age in months and days and in days.
  The ring shows the current year of life in 12 monthly segments.
- **Time and date** at the top, with a small alarm clock next to the time while an alarm is set.
- **Three fields at the bottom**, heart rate, steps and battery by default. Each one can show
  heart rate, steps, battery, calories, floors climbed, intensity minutes, Body Battery, stress
  or notifications, or be switched off. On newer watches (Connect IQ 4.2+), tapping a field opens
  the matching widget on the watch. The fields are grey, so colors only stand for the pregnancy.
  A low battery (15% or less) is red.
- **Text lines can be hidden**: the week and the countdown next to the illustration can each
  be switched off. The remaining content moves to fill the space.
- **Demo mode**: until a due date is set, a sample date is shown, marked "Demo data" at the top.

## Always-on and power saving

| AMOLED (e.g. Forerunner 265) | Always-on | MIP (e.g. fēnix 7 Pro) |
|:---:|:---:|:---:|
| <img src="docs/screenshots/third-trimester.png" width="220"> | <img src="docs/screenshots/always-on.png" width="220"> | <img src="docs/screenshots/fenix7pro-mip.png" width="220"> |

- **MIP watches** show the full watch face in low-power mode too, updated once a minute.
  There are no seconds, so this costs no extra battery.
- **AMOLED watches** show only the time and the week of pregnancy in dimmed colors in always-on mode.
  The text shifts diagonally by a few pixels every minute to prevent burn-in.
  Checked in the simulator: less than 2% of the pixels are lit (10% is allowed), and the 24-hour simulation shows no burn-in.
- When always-on is turned off, the watch simply switches the display off. The watch face needs no extra code for this.

## Setup

You can enter the date in two ways:

1. **In the Connect IQ app** on your phone, in the watch face settings.
2. **On the watch** via *Customize watch face*. The first time, a short wizard starts:
   choose due date or last period, set the date, choose how weeks are counted, done.

| Setting | Meaning |
|---|---|
| Due date | the estimated due date from your doctor |
| Last period | first day of the last period. The due date is calculated from it (+280 days), and vice versa. |
| Week counting | *started week* (6w 3d = week 7, common in Germany) or *completed weeks* (6w 3d = week 6) |
| Beginning of 2nd / 3rd trimester | the week each trimester starts (12–14 and 26–29), because doctors count this differently |
| Baby is born, date of birth, baby's name | switches to baby mode |
| Week / age, Countdown / months | show or hide the two text lines next to the illustration (both on by default). In baby mode, the first one is the name and the age in days. |
| Left, middle and right field | what the three fields at the bottom show, or *Off* |

On first start, the week counting follows the watch language: *started week* in German, *completed weeks* otherwise.

## Languages

English, German, French, Italian, Spanish and Simplified Chinese.

## Supported watches

Connect IQ 3.2 or newer with a round color display, including:

- **fēnix** 5 Plus, 6, 7, 8, 9 and E, as well as Enduro, Epix 2 and MARQ
- **Forerunner** 165, 170, 245, 255, 265, 570, 645 Music, 745, 945, 955, 965 and 970
- **Venu** 1 to 4, Venu X1, vívoactive 3 Music, 4, 5 and 6
- **Approach**, **D2**, **Descent** and **Instinct 3 AMOLED**

The complete list is in [manifest.xml](manifest.xml).

## Images

The scripts need Python with Pillow and Microsoft Edge.

| Script | Makes |
|---|---|
| [store/make_icons.py](store/make_icons.py) | the illustrations in `resources/drawables/IconSize` |
| [store/make_hero.py](store/make_hero.py) | the hero images in English and German |
| [store/make_gif.py](store/make_gif.py) | the animated image for the store |

## Sources

The length and weight per week come from [babelli.de](https://www.babelli.de).
They are averages and are no substitute for a medical examination.

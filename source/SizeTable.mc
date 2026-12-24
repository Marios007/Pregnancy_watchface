import Toybox.Lang;
import Toybox.Graphics;

//! Colors of the WoP widget: soft rose -> violet -> sky blue, apricot in baby mode.
//! All are exact colors of the 64-color MIP palette, so they look the same on MIP and AMOLED.
const TRI1_COLOR = 0xFF55AA; // rose
const TRI2_COLOR = 0xAA55FF; // violet
const TRI3_COLOR = 0x55AAFF; // sky blue
const BABY_COLOR = 0xFFAA55; // apricot

// the same colors darkened, for the part of the ring that is still to come:
// [1st, 2nd, 3rd trimester, baby] for AMOLED and for the 64 colors of the MIP displays
const DIM_AMOLED = [0x5C2440, 0x41265E, 0x234567, 0x5C3E22];
const DIM_MIP = [0xAA0055, 0x5500AA, 0x0055AA, 0xAA5500];

function trimesterColor(trimester as Number) as Number {
    switch (trimester) {
        case 1: return TRI1_COLOR;
        case 2: return TRI2_COLOR;
        case 3: return TRI3_COLOR;
    }
    return Graphics.COLOR_WHITE;
}

//! size and weight per started week (source: babelli.de, same table as in the WoP widget)
//! [length, weight, illustration]
function sizeForWeek(week as Number, valid as Boolean) as Array {
    if (!valid) {
        return ["--", "--", Rez.Drawables.baby];
    }
    switch (week) {
        case 0: case 1: case 2: case 3: case 4:
            return ["0 mm", "0 g", (week < 4) ? Rez.Drawables.size0 : Rez.Drawables.size4];
        case 5:  return ["2 mm", "0 g", Rez.Drawables.size5];
        case 6:  return ["4 mm", "0.1 g", Rez.Drawables.size6];
        case 7:  return ["5 mm", "0.2 g", Rez.Drawables.size7];
        case 8:  return ["15 mm", "0.5 g", Rez.Drawables.size8];
        case 9:  return ["20 mm", "2 g", Rez.Drawables.size9];
        case 10: return ["28 mm", "4 g", Rez.Drawables.size10];
        case 11: return ["4 cm", "8 g", Rez.Drawables.size11];
        case 12: return ["5 cm", "16 g", Rez.Drawables.size12];
        case 13: return ["6 cm", "23 g", Rez.Drawables.size13];
        case 14: return ["8 cm", "40 g", Rez.Drawables.size14];
        case 15: return ["9 cm", "90 g", Rez.Drawables.size15];
        case 16: return ["10 cm", "114 g", Rez.Drawables.size16];
        case 17: return ["11 cm", "144 g", Rez.Drawables.size17];
        case 18: return ["12.5 cm", "179 g", Rez.Drawables.size18];
        case 19: return ["13.5 cm", "222 g", Rez.Drawables.size19];
        case 20: return ["14 cm", "272 g", Rez.Drawables.size20];
        case 21: return ["25 cm", "330 g", Rez.Drawables.size21];
        case 22: return ["27 cm", "398 g", Rez.Drawables.size22];
        case 23: return ["28 cm", "476 g", Rez.Drawables.size23];
        case 24: return ["30 cm", "565 g", Rez.Drawables.size24];
        case 25: return ["32 cm", "665 g", Rez.Drawables.size25];
        case 26: return ["34 cm", "778 g", Rez.Drawables.size26];
        case 27: return ["35 cm", "902 g", Rez.Drawables.size27];
        case 28: return ["37 cm", "1040 g", Rez.Drawables.size28];
        case 29: return ["38 cm", "1189 g", Rez.Drawables.size29];
        case 30: return ["40 cm", "1350 g", Rez.Drawables.size30];
        case 31: return ["41 cm", "1523 g", Rez.Drawables.size31];
        case 32: return ["42 cm", "1707 g", Rez.Drawables.size32];
        case 33: return ["43 cm", "1901 g", Rez.Drawables.size33];
        case 34: return ["44 cm", "2103 g", Rez.Drawables.size34];
        case 35: return ["46 cm", "2312 g", Rez.Drawables.size35];
        case 36: return ["47 cm", "2527 g", Rez.Drawables.size36];
        case 37: return ["48 cm", "2746 g", Rez.Drawables.size37];
        case 38: return ["49 cm", "2966 g", Rez.Drawables.size38];
        case 39: return ["50 cm", "3186 g", Rez.Drawables.size39];
        case 40: return ["50 cm", "3404 g", Rez.Drawables.size40];
    }
    return ["52 cm", "3600 g", Rez.Drawables.size40]; // overdue
}

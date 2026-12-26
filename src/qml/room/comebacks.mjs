// What Bagira has to say while you play against her, at the dartboard and at the hoop on the door: her lines, when one is called for, and which it is.
// Nothing in here draws or speaks; Banter.qml does, for the games that darts.mjs and hoop.mjs keep.
import { total, finish } from "./darts.mjs";
import { lastBall } from "./hoop.mjs";

// Short, as they stand on one line of the card under the board: sixty-two letters at the most.
export const SAID = {
  start: ["You throw first. I want to see what I am dealing with.",
          "House rules: no crying, and mind the tail.",
          "I shall be down here. Try not to look worried.",
          "I had a nap for this. You should have, too."],
  youMiss: ["The board is the round thing.",
            "And yet you never miss your mouth.",
            "Snowflake lives behind that wall. He felt that.",
            "Were you aiming at the lamp? Then well done.",
            "I will say you were pushed."],
  youLow: ["I have coughed up better.",
           "Were your eyes open? Mine were not.",
           "My wool scores more than that, and it is wool.",
           "Do not worry. I have told nobody yet.",
           "I would slow down for you, but I am sitting already."],
  youFair: ["Not bad. A slow moth would have been worried.",
            "Respectable. I nearly looked up.",
            "Hm. I would have put it a whisker to the left.",
            "You may keep that one."],
  youGood: ["So that is the thumping I hear at night.",
            "Careful. I might have to open both eyes.",
            "That was luck. I am a black cat, I know luck.",
            "Do that again. You cannot, can you?"],
  youGreat: ["It was dark. I saw nothing.",
             "My tail twitched. It means nothing.",
             "Fine. Now I am awake.",
             "Who taught you that? It was not me."],
  youMost: ["One hundred and eighty. Excuse me, I must wash my leg.",
            "That was a purr. It slipped out. Forget it."],
  youBust: ["Too much. I know the feeling: the third dinner.",
            "Greedy. That is my job.",
            "Back you go. I shall keep your place warm.",
            "You ran out of fingers to count on."],
  herMiss: ["That brick looked at me first.",
            "I meant that. The vase was also deliberate.",
            "I was aiming for a moth."],
  herLow: ["There was a draught.",
           "Somebody opened a tin. I heard it.",
           "I felt sorry for you. It has passed.",
           "That was my left paw."],
  herGreat: ["Shall I leave it in, so you can look at it?",
             "I would like that one framed.",
             "Four paws and no thumbs. How is your arm?",
             "You may clap. Quietly, please."],
  herBust: ["Sums. Who put sums in a game?",
            "The board hangs too low. Or too high. I will let you know.",
            "I got greedy. Somewhere there is tuna."],
  youNear: ["You can finish this. No pressure. I am only staring.",
            "One good turn and you have it. I may sneeze."],
  herNear: ["I am nearly done. Shall I throw slower?",
            "One more turn from me. Do you cry, or is it more a sulk?"],
  youLead: ["You are well ahead. I have a hair in my throat.",
            "Go on, run ahead. Mice do that, too."],
  herLead: ["I could play the rest with my tail.",
            "Shall I look away for a turn or two?"],
  slow: ["Take your time. I can shed while I wait.",
         "I washed both ears while you thought about it.",
         "I have had shorter naps."],
  youWon: ["You won. I let you. Ask anybody.",
           "You won. I will be on the bookcase, facing the wall.",
           "Again. That one was practice.",
           "Fine. You may scratch behind my left ear."],
  herWon: ["Nine lives, and I needed only one.",
           "A good game. Mostly mine.",
           "Do not be sad. You held the darts beautifully.",
           "Again? I am free until dinner."],
  // at the hoop
  hoopStart: ["And that is a dunk. One point. Your ball.",
              "No hands. Did you see that? No hands. One to me.",
              "That is how it is done. Now you, with your thumbs.",
              "One point for the short one. Your turn."],
  // (before a dunk, as she stretches where she starts from: she warms up first)
  hoopWarm: ["Let me stretch a bit.",
             "Let me warm up.",
             "One moment. Front end down, back end up.",
             "One moment. My back legs are still asleep.",
             "Hold the ball. I am limbering up.",
             "Wait. Nobody dunks cold.",
             "The back legs first. They are the expensive ones.",
             "Front paws, back paws, then the spine. Do not rush me."],
  // (her word on the dunk that opened it: with one turn in the air, off the painter's chair, or from the top of the bookcases)
  hoopSpin: ["Once round, and still through. One to me. Your ball.",
             "I turned round to see your face. Worth it. One point.",
             "I was chasing my tail, and the ring was there. One to me."],
  hoopChair: ["Off the painter's chair. It has its uses. One to me.",
              "There is paint on my paw now. One point.",
              "From the chair to the ring. No hands. One to me."],
  hoopShelf: ["I was asleep up there a minute ago. One to me.",
              "Bookcase to ring, through the air. One point. Your ball.",
              "Did you look up? Nobody ever looks up. One to me."],
  hoopClean: ["It never even touched the ring. I dislike that.",
              "Clean. I shall say the net was loose.",
              "Two points. Who let you in here?"],
  hoopIn: ["It bounced in. You call that a throw?",
           "I looked away and it went in. I will not do that again.",
           "One point. Do not hang it on the wall."],
  hoopRow: ["Three in a row. Show me your shoes.",
            "Stop that. I have a name to lose."],
  hoopMiss: ["The ring said no.",
             "My water bowl is over there, if you were aiming for it.",
             "Was that the whole throw?",
             "That door has done nothing to you."],
  hoopAir: ["You nearly missed the door. I have seen you walk through it.",
            "I felt the wind. My fur has a parting now.",
            "Were you throwing it to somebody?"],
  hoopHerIn: ["In is in.",
              "It asked the ring first. Good manners.",
              "One for the cat."],
  hoopHerClean: ["Did you hear that? No. Nobody did.",
                 "Two points, no thumbs.",
                 "Write that one down. I will wait."],
  hoopHerMiss: ["Somebody breathed.",
                "The door moved.",
                "I was testing the ring. It holds.",
                "That one was for the mouse."],
  hoopLast: ["Your last ball. I am not looking. I am looking.",
             "Last ball. Do not think about me. I am here, though."],
  hoopSlow: ["It is a ball. You let go of it. That is the game.",
             "Throw it, or I go to sleep on it."],
  hoopWon: ["You won. The ball is still mine.",
            "Fine. You are taller. That is all it was.",
            "Enjoy it. I decide when we play again."],
  hoopHerWon: ["Beaten by somebody who sleeps all day.",
               "I am thirty centimetres tall, and you lost to me.",
               "Good game. You may carry my ball back."],
};

// What the dart that has just landed calls for: [which of the above, how often she says something about it], or null.
// What is said for certain may also cut her own last words short.
export function onDart(g) {
  const you = g.who === 0, t = total(g), last = g.turn[g.turn.length - 1];
  if (g.winner >= 0) return [you ? "youWon" : "herWon", 1];
  if (g.bust) return [you ? "youBust" : "herBust", 1];
  if (last && !last.value) return [you ? "youMiss" : "herMiss", 0.6];
  if (!g.over) return null;
  if (!you) return t >= 100 ? ["herGreat", 0.7] : t < 26 ? ["herLow", 0.6] : null;
  return t === 180 ? ["youMost", 1] : t >= 100 ? ["youGreat", 1] : t >= 60 ? ["youGood", 0.5] : t >= 26 ? ["youFair", 0.3] : ["youLow", 0.6];
}
// And your next turn: how the game stands. Each of these is said once in a game.
export function onTurn(g) {
  if (g.who !== 0 || g.winner >= 0) return null;
  if (finish(g.left[0], 3, g.double)) return ["youNear", 1];
  if (finish(g.left[1], 3, g.double)) return ["herNear", 1];
  const ahead = g.left[1] - g.left[0];
  return ahead > 110 ? ["youLead", 1] : ahead < -110 ? ["herLead", 1] : null;
}
export const ONCE = ["youNear", "herNear", "youLead", "herLead", "slow", "hoopSlow"];
// The same for a ball at the hoop: g as it stands after it, `hit` whether it touched ring, board or wall on its way.
export function onBall(g, hit) {
  const you = g.winner >= 0 || g.who === 1, v = g.last;                       // (you have the last ball of a game)
  if (g.winner >= 0) return [g.winner ? "hoopHerWon" : "hoopWon", 1];
  if (lastBall(g)) return ["hoopLast", 1];
  if (!you) return [v === 2 ? "hoopHerClean" : v ? "hoopHerIn" : "hoopHerMiss", v === 2 ? 0.7 : 0.4];
  if (v && g.row[0] === 3) return ["hoopRow", 1];
  return v ? [v === 2 ? "hoopClean" : "hoopIn", v === 2 ? 0.7 : 0.4] : [hit ? "hoopMiss" : "hoopAir", hit ? 0.4 : 0.9];
}

// One of her lines for it. `told`: those she has used, by where they stand in their list; it is kept up to date here,
// so that she repeats herself only when she has been through them all, and never twice running. `first`: which of them
// go before the others (those she can say in the language of the app).
export function pick(kind, told, random = Math.random, first = null) {
  const all = SAID[kind], used = told[kind] || [];
  let free = all.map((_, i) => i).filter((i) => used.indexOf(i) < 0);
  if (!free.length) { free = all.map((_, i) => i).filter((i) => i !== used[used.length - 1]); told[kind] = []; }
  if (first) { const those = free.filter((i) => first(all[i])); if (those.length) free = those; }
  const i = free[Math.min(free.length - 1, Math.floor(random() * free.length))];
  told[kind] = (told[kind] || []).concat([i]);
  return all[i];
}

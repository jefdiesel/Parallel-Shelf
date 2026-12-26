import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { make, plural } from "../src/qml/lang.mjs";
import { TEXTS } from "../src/qml/serbian.mjs";

const t = make(TEXTS);

test("Serbian: the word that goes with a number", () => {
  const book = (n) => plural(n, "knjiga", "knjige", "knjiga");
  for (const n of [1, 21, 101]) assert.equal(book(n), "knjiga");
  for (const n of [2, 3, 4, 22, 104]) assert.equal(book(n), "knjige");
  for (const n of [0, 5, 11, 12, 14, 20, 111, 112]) assert.equal(book(n), "knjiga");
  assert.equal(t("3 darts"), "3 strelice");
  assert.equal(t("12 darts"), "12 strelica");
});

test("a text is found whole, with something in it, by its parts and by its sentences", () => {
  assert.equal(t("Close"), "Zatvori");
  assert.equal(t(" Close"), " Zatvori");
  assert.equal(t("Privacy: on"), "Privatnost: uključena");
  assert.equal(t("Download “Utopia”"), "Preuzmi „Utopia“");
  assert.equal(t("taken  ·  on this machine"), "uzeto  ·  na ovom uređaju");
  assert.equal(t("Leviathan  ·  on Your Shelf"), "Leviathan  ·  na Tvojoj polici");
  assert.equal(t("Under construction. This one works."), "U izgradnji. Ovo radi.");
  assert.equal(t("Keep what\nyou read."), "Sačuvaj ono\nšto čitaš.");
});

test("what the table does not know stays as it is, whole", () => {
  for (const s of ["", "Leviathan", "Thomas Hobbes", "42%", "Under construction. Nobody wrote this sentence down.", undefined, null, 7]) assert.equal(t(s), s);
});

test("a title with signs in it goes through unharmed", () => {
  for (const title of ["$& and $1", "What? (vol. 2) [new]", "{1t}"]) assert.equal(t("Download “" + title + "”"), "Preuzmi „" + title + "“");
});

test("every Serbian text has the holes of its English one, and no Cyrillic slipped in", () => {
  for (const [en, sr] of Object.entries(TEXTS)) {
    const holes = (en.match(/\{#?\}/g) || []).length;
    for (const m of sr.matchAll(/\{(\d)/g)) assert.ok(+m[1] >= 1 && +m[1] <= holes, en);
    assert.ok(!/[Ѐ-ӿ]/.test(sr), en);
    assert.ok(sr.trim() !== "", en);
  }
  const keys = [...fs.readFileSync(new URL("../src/qml/serbian.mjs", import.meta.url), "utf8").matchAll(/(?<=[{,\n ])"((?:[^"\\]|\\.)*)": "/g)].map((m) => m[1]);
  assert.equal(new Set(keys).size, keys.length, "no text is there twice");
});

test("a line the app puts together is translated to its end", () => {
  const t = make(TEXTS)
  for (const [english, serbian] of [
    ["Coming through the mixnet: 42%. The route is slow right now: every piece travels through several relays, and that is what makes it hard to tell who asked. It goes on by itself.",
     "Stiže kroz mixnet: 42%. Ruta je trenutno spora: svaki deo prolazi kroz više posrednika, i baš zato je teško znati ko traži. Nastavlja se samo."],
    ["12 found  ·  click one to read it", "Pronađeno: 12  ·  klikni na knjigu da je čitaš"],
    ["+ 3 more  ·  E to read them all", "+ još 3  ·  E za sve"],
    ["Yours  ·  3 of 12", "Tvoje  ·  3 od 12"],
    ["3 pictures are yours  ·  5 from other readers", "3 slike su tvoje  ·  od drugih čitalaca: 5"],
    ["Privacy: on  ·  no mixnet", "Privatnost: uključena  ·  bez mixneta"],
    ["Party: off", "Žurka: isključena"],
    ["3 of 5 books ticked", "Izabrano: 3 / 5 knjiga"],
    ["21 books have arrived", "21 knjiga je stigla"],
    ["Finished in 24.", "Završeno sa 24 strelice."]]) assert.equal(t(english), serbian)
})

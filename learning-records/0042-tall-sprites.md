# Tall sprites and the ten-per-line limit

The user wrote `sprite_height` and `line_sprites`, changed `sprite_pixel` for both heights, and rewrote the sprite part of `screen_pixel` so that the sprite further left wins. All 205 tests pass, and every frame matches the prototype's in the demo and five games. Link's Awakening runs, and was the user's own test of the lesson.

**Evidence:** `sprite_height` was right first time, with the mask for bit 2. In `line_sprites`, the saving, counting and stopping were right first time, and so was the final structure of `screen_pixel` after one round of hints. Slips: `height` used for the columns too; `<= height`, `0..=40` and `~ height` (three off-by-one errors); `|= 0xFE` for `&= 0xFE`; a `!` left over from a copied condition; `best`, a sprite's number, compared with an X; `sprites[:]` for `sprites[:count]`.

**Also:** Zelda froze because LCDC started at 0, so `LY` never moved. The user added the real starting values and asked whether they should apply to every ROM, which is the right question. On 2026-12-29 the user also found the early line drawing (fixed in f78fb0c) from one row of pixels on Pokémon Red's title screen.

**Implications:** the new pattern of slips is the last index against the size. Keep "how many" and "the last one" apart in explanations. `&=` to clear and `|=` to set needs another round: MBC5's bank number, built from two writes, is a natural place.

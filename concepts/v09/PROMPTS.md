# Đợt hình v09: hình riêng cho kỹ năng, thẻ trong trận, luật ngày, nút thưởng

Vẽ bằng ChatGPT ngày 28/12/2026, kèm `concepts/v08/icons_arena.png` làm mẫu nét. Mỗi tờ 1024x1024, 4x4 ô, nền đen tuyền, không khung, không chữ. Cắt bằng `python tools/cut_v09.py`.

## skills_a.png
Generate an image. A 4x4 sheet of 16 mobile game skill icons in EXACTLY the same art style as the attached sheet: chunky hand-painted cartoon fantasy, thick dark outline, bright readable silhouette, gold, dark iron and teal gem accents. Pure black background, square 1024x1024, each icon centered in its own equal cell with clear empty space around it, nothing touching another cell. No text, no letters, no numbers, no frames, no cell borders. Each icon is one simple bold symbol readable at 48 pixels.
Row 1: (1) a burning red-orange heart with flames, (2) a muscular chest wearing bronze plate armor, (3) a swirling circular green-white wind ring, (4) a glowing green healing cross made of leaves.
Row 2: (5) two iron war hammers side by side joined by one chain, (6) a small golden tornado with a hammer head spinning inside, (7) an iron hammer head coated in blue ice crystals, (8) a blue ice crystal exploding into shards.
Row 3: (9) an iron chain covered in sharp spikes, (10) a snowstorm vortex with big snowflakes, (11) a hooded silhouette fading into purple mist, (12) a steel round shield with an arrow broken on it.
Row 4: (13) a huge iron gauntlet fist, (14) an armored figure bursting a round orange shockwave, (15) a dark steel helmet cracking into flying pieces, (16) an oversized giant stone hammer lifted by a small arm.

## skills_b.png
Generate an image. Second 4x4 sheet of 16 icons, same rules and the same art style as before, pure black background.
Row 1: (1) a golden phoenix rising from a cracked helmet, (2) one lightning bolt jumping between three round orbs, (3) an arm swinging a hammer with fast yellow speed lines, (4) a red bronze war drum with sound waves and two drumsticks.
Row 2: (5) a storm cloud dropping many blue lightning bolts, (6) a white fox mask with purple flame wisps, (7) a crescent moon and hourglass in purple light, (8) a very long iron chain in an S curve with a hammer head at the end.
Row 3: (9) an iron hammer head on fire, (10) a rolled white bandage with a red cross, (11) a charging crowd of three small iron helmeted soldiers with dust, (12) a cracked glass heart with a sword behind it.
Row 4: (13) a television play button screen with a golden no-entry ring over it, (14) a kneeling hero silhouette standing up in a pillar of golden light with wings, (15) two overlapping piles of iron ingots and teal gems with a golden up arrow, (16) a silver shield medal protected by golden laurel and a small padlock.

## stand.png (bục và khung chân dung ở Bảng xếp hạng)
Kèm sáu huy hiệu hạng làm mẫu nét. Cắt bằng `python tools/cut_board.py`.
Generate an image, landscape 1536x1024, in EXACTLY the same art style as the attached rank badges. Flat solid magenta background. TOP HALF: one wide winners podium seen from the front, three connected carved dark stone blocks with brass trim, center tallest, left medium, right lowest, same width, flat empty tops; gold, silver and bronze blank front plates with laurel. BOTTOM HALF: three round portrait frames with empty magenta inside: gold ring with crown and laurel, silver ring with wings, bronze ring with rivets. No text, no numbers, no people.

## bg_win.png (nền lúc thắng)
Kèm nền cũ, nhờ vẽ lại y cảnh đó, bỏ nhân vật lạ, thêm cờ xanh và nắng sớm. Lưu thành `assets/ui/bg_win.jpg`.

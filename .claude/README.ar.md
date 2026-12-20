# نظام تطوير باليموريا

هذا المجلد يخلي Claude يشتغل على اللعبة مثل فريق كامل، وكل واحد يعرف شغله.

## المهارات الثمانية (`skills/`)
| المهارة | شغلها |
|---|---|
| palimoria-game-director | الرؤية والقرارات وسجل القرارات وتقدير الوقت |
| palimoria-art-direction | الهوية البصرية والمناطق والخلفيات والإضاءة |
| palimoria-character-design | البطل وحركاته وفريماته والشخصيات الثانية |
| palimoria-visual-polish | تلميع الشكل: الدقة والحواف والإضاءة والأجواء والمؤثرات ونعومة الحركة، مع صور قبل وبعد |
| palimoria-items-abilities | الأسلحة والقدرات والأغراض والمتجر والتوازن |
| palimoria-worldbuilding | المناطق الست عشرة والقصة والزعماء وبناء الغرف |
| palimoria-ui-ux | الواجهة والأزرار والقوائم واللغتين وأحجام الشاشات |
| palimoria-godot-developer | البرمجة بگودو والبناء السحابي |
| palimoria-quality-review | الفحص والمراجعة وتحليل ڤيديوهات الأخطاء |

## الوكلاء الأربعة (`agents/`)
مدير فني، ومصمم لعبة، ومبرمج گودو، ومختبر. كل واحد بيه مهاراته وما يتدخل بشغل غيره.

## الأوامر (`commands/`)
`/palimoria-design` تصميم · `/palimoria-build` تنفيذ · `/palimoria-review` مراجعة ·
`/palimoria-world` عالم ومناطق · `/palimoria-ui` واجهات · `/palimoria-test` اختبار

## الذاكرة
`CLAUDE.md` بجذر المشروع: تعريف اللعبة والقرارات اللي ما تتغير بدون موافقتك.
المعلومات الكبيرة بمجلد `Docs/Reference/`.

## الفحص
- `python3 tools/check_claude_setup.py` يفحص هذا النظام كله.
- `bash .claude/skills/palimoria-quality-review/scripts/check_all.sh` يفحص اللعبة.

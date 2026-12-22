# 実行パターン一覧（号令＝TJR に一元化・2026-07-04 改／F 修復ストリーム追加・2026-07-24）

> **【最重要・2026-07-04】生成バッチの号令は `TJR処理` 1 本に統一した。** 旧パターン（TX-MARCH /
> TX-PICK / JX）は**廃止**。TJR が「大元の号令＝指揮者」で、TX新規（T）／JX新規（J）／TX欠番補完（R）
> ／修復（F・2026-07-24 新設）を 1 号令で束ねる。実生成は各エンジン（`tx-v13-runner.ps1`／`jx-batch-runner.ps1`）へ委譲する。
> チャットで「**TJR処理 刑訴**」のように科目名を添えて指示すれば起動する。両 PC・全セッション共通の語彙。

> **【全ストリーム休止・2026-12-22 ユーザー指示「TJRの号令を当分の間、司法試験・司法書士試験関連は停止して、賃管・宅建関連を生成するようにして」】この TJR は全ストリーム
> （F・T・J・R・Q・S・G・D・I）を休止中。** 号令（`scripts/patterns/TJR.ps1`・夜間タスク `BarExam-Night-TJR` を含む）は、何も生成せず・何も commit せずに
> 「休止中」と号令の回し先を表示して exit 0 で終わる（その前に pull だけして、相手 PC が再開を push していれば拾う）。
> **号令の回し先＝fudosan-exam（宅建・賃管）の TJR**（あちらのクローンで `pwsh -NoProfile -File scripts/TJR.ps1`）。司法書士（shoshi-exam）の TJR も休止中。
>
> - 単一情報源＝`scripts/tjr-paused.json`（`pausedStreams`＝止めるストリーム／`redirectTo`＝号令の回し先の表示／`since`・`reason`＝表示用）。
> - `pausedStreams` に載っているストリームは `-Only` で名指ししても動かない。**F・T・R も同じ**（12/22 より前の `TJR.ps1` は J・Q・S・G・D・I しか見ておらず、
>   F・T・R は書いても止まらなかった）。今回だけ回す＝`-IgnorePause`。
> - ファイルが壊れて読めないときは**全部休止**として扱う（止めるためのスイッチなので、壊れたら動く、にはしない。12/22 より前は「休止なしで続行」だった）。
> - 回している最中に休止が届いたら、次のバッチ頭の pull の後に読み直してそこで終わる。
> - **再開はユーザーの指示を受けてから** `pausedStreams` から外す。F・T・J・R を外せば 12/22 より前の状態（下の 10-19 の注記＝TX 公式と JX 本体だけ）へ戻る。
> - 対象外＝エンジンを直接叩く経路（`tx-v13-runner.ps1`・`jx-batch-runner.ps1`）と、号令でない依頼（番号指定の生成・`/new-tx`・`/new-jx`・`/rb`）。

> **【休止・2026-10-19 ユーザー指示】この TJR は TX 公式と JX 本体だけ（F・T・J・R）を回す。** Q・S・G・D・I は
> `scripts/tjr-paused.json` の `pausedStreams` で休止中（`-Only` で指定しても動かない・一時的に動かすときは `-IgnorePause`）。
> JX の副産物（RX・TREE・ARIADNE・PERIPATOS）は `pauseByproducts` で休止中（J は JX の HTML＋TTS 台本まで）。副産物の常駐スイープ
> （`rx-arb-autofill.ps1`）も `pauseAutofill` で止めてある。空いた分は shoshi-exam の TJR（STX＋記述式 HX/KX）へ回す。
> 再開は同ファイルから外す。bar-exam のセッションから shoshi-exam の TJR を回すときは「**TJR処理 司法書士**」と言う
> （下の「司法書士（shoshi-exam）の TJR を回す合言葉」）。
>
> **【shoshi-exam の TJR も休止・2026-12-12 ユーザー指示「TJR処理について、司法書士関連を休止して」】** 回し先だった shoshi-exam の
> TJR は全ストリーム休止中（単一情報源＝shoshi-exam の `scripts/tjr-paused.json`）。「TJR処理」の号令では司法書士の側を回さない。
> 合言葉「TJR処理 司法書士」も休止中は起動せず、休止中であることを伝える（再開はユーザーが言ったときだけ）。
> bar-exam 側の休止（Q・S・G・D・I と副産物）はそのまま。

## TJR の7ストリーム

| 記号 | ストリーム | 内容 | エンジン | 恒久/過渡 |
|---|---|---|---|---|
| **F** | 修復（エラー品・未完成品の回収・2026-07-24 新設） | 毎バッチ**先頭**で `tjr-audit.py` が全科目を監査：**①公式欠落**（`_lex` だけあって公式が無い。公式のみ・`_lex` なしは 2026-10-18 以降の正常形）**②途切れ**（`</html>`なし）**③プレースホルダー残骸**（`{{SLOT}}`）**④サイズ異常 ⑤未コミット残骸**（検証PASS→**回収コミット**のみ・FAIL→再生成）を検出し、入力PDF（JXは＋逐語）が残るものを**修復再生成**。G66/G69 のみの失敗は `tx-sysmap-fit.py`（決定論）で無料修復。**同一問題 2 回失敗で自動再試行停止＝ESCALATE**（`logs/tjr-repair-report.md`）。対象ゼロなら数十秒の監査だけで素通り | `scripts/tjr-audit.py`（検出）＋`tx-v13-runner.ps1 -RepairIds`／`jx-batch-runner.ps1 -RepairNumbers`（再生成） | 恒久（常設の安全網） |
| **T** | 新規TX生成（フロンティア前進） | `inputs/000_TX/{科目}` の未生成番号のうち**公式の最大既存番号より先**を最若番から（過去帯の欠番は R の領分＝二重処理防止・2026-07-18）。**v13 公式のみ＝`000_TX` に本物5択＋v13 記述カードの 1 ファイル（`_lex` は作らない＝2026-10-18 二系統廃止）** | `scripts/tx-v13-runner.ps1` | 恒久（未生成が尽きるまで） |
| **J** | 新規JX生成 | `inputs/001_JX/{科目}` の未生成番号を最若番から。JX＋**副産物 RX/TREE/ARIADNE**＋TTS台本＋配置 | `scripts/jx-batch-runner.ps1`（内部エンジン） | 恒久 |
| **R** | さかのぼり（欠番補完） | **公式最大番号以下の欠番**（PDFあり・公式なし＝過去帯の未生成穴。例：刑法 15-54/304-309/312-323 の58件）を公式のみで**補完生成**（2026-07-18 ユーザー確定「刑法58件未生成の分をR再生成と併せる」）。旧 (a)＝旧版 `_lex` を PDF から作り直す処理は、TX を公式のみにした 2026-10-18 に廃止 | `scripts/tx-v13-runner.ps1 -Regen` | **過渡＝全件最新化で自然消滅** |
| **Q** | §v13q 付随・特別枠（2026-07-28 新設） | **刑訴TX の既存 `_lex`（v13）で答案圧縮（`tx-anscomp-line`）未展開の残件**（設置時点＝081-179 の99本）を若番から **1バッチ10本ずつ** headless（Opus 5 固定・エフォート low＝`-Model claude-opus-5`）で §v13q 改訂（✍答案圧縮＋GIST自己完結＋訂正チップ最小化＋#basis空箱hidden）。レシピ正典＝`docs/v13q-handover.md`／プロンプト＝`prompts/v13q-headless.md`。ランナーが validate-tx-core＋check-tx-lex-engine を再検証し **PASS のみ 1問ずつ commit/push**（FAIL はロールバック・同一問題2回失敗で ESCALATE）。二台衝突は claim（`{ID}_v13q`）＋リモート改訂済み検知で回避 | `scripts/v13q-runner.ps1` | **過渡＝残件ゼロ（完遂）で「該当なし」SKIP＝自然消滅** |
| **S** | §v13v「📖 ものがたり」付随・特別枠（2026-08-22 新設） | **正誤表の各記述に `data-brief-story`（物語解説の全体＋当該記述の要約＋具体例）が未執筆の `_lex`** を、**仕事のある科目へ均等に配る**（ラウンドロビン・2026-08-31 ユーザー指示・`-MaxS` 既定10本／科目内は若番順／「TJR処理 刑訴」で寄せられる）でheadless（Opus 5 固定・エフォート low）で執筆。土台（`TX-VERDICT-STORY` CSS＋`appendStoryLine`）が無いファイルはランナーが `tx-lex-verdict-redesign.py` で先に注入する。レシピ正典＝`docs/v13v-handover.md`／プロンプト＝`prompts/v13v-headless.md`／素材＝`scripts/v13v-extract.py`／注入＝`scripts/v13v-inject.py`。ランナーが validate-tx-core＋check-tx-lex-engine を再検証し **PASS のみ 1問ずつ commit/push**（FAIL はロールバック・同一問題2回失敗で ESCALATE）。二台衝突は claim（`{ID}_v13v`）＋リモート執筆済み検知で回避。**2026-08-28 改定**＝ものがたり帯は「体系的位置づけ・趣旨・考え方のコツ・実務での動き方＋具体例」で書く（旧型＝出題構造・解答技術の解説は書かない）。旧型で執筆済みのファイルは `-Rewrite` で新型へ書き直す（TJR は未執筆が尽きたら自動で `-Rewrite` にフォールバック。判定＝ものがたり本文 200 字未満の行があれば旧型・注入は `--force`・claim/台帳は `_v13v2`／`#rw` で別枠） | `scripts/v13v-runner.ps1` | **過渡＝残件ゼロ（完遂）で「該当なし」SKIP＝自然消滅** |
| **G** | §v14 THE GIST ストーリー型の付随・特別枠（2026-09-17 新設） | **旧型（1 段落）の 💡THE GIST が残る v13 `_lex`**（設置時点＝903 本：刑法281・刑訴312・民法227・民訴83）を、S と同じく**仕事のある科目へ均等に配る**（ラウンドロビン・`-MaxG` 既定10本／科目内は若番順／「TJR処理 刑訴」で寄せられる）で headless（Opus 5 固定・エフォート low）が JSON 仕様を執筆 → `scripts/tx-gist-story.py apply` で組む。対象判定の単一情報源＝`tx-gist-story.py pending`（v13 でない旧版は R の領分なので除外）。ランナーが決定論で判定＝①`check`（全カードがストーリー型・構造・○×の向き）②`scope`（git HEAD と比べて GIST 行と CSS 区画以外が不変／GIST 行が仕様から組んだ HTML と一致／GIST にだけ出てくる判例＝ファイル外からの持ち込みが無い）③`css --check`（正典と一致）④validate-tx-core ⑤check-tx-lex-engine（当該ファイルだけ＝`TX_ENGINE_SKIP_CORPUS=1`）を全部 PASS したときだけ 1問ずつ commit/push（FAIL はロールバック・同一問題2回失敗で ESCALATE・連続3件で打ち切り）。コーパス横断の判例元号割れゲートはバッチ前に1回（NG なら G を見送り・strike なし）。headless が対象外の追跡ファイルを変えたら元に戻して FAIL。claude が何も書かずに死んだ（ログイン切れ等）ら strike なしで停止し exit 2＝TJR は以後のバッチで G を止める。`-NoPush`/`-NoCommit` では claim を取らない。行構造のせいでツールが書き換えられないファイル（2026-09-17 時点 刑訴TX252＝全体が1行）は `pending --unreplaceable` に分けて対象外。push 追随で CSS 区画が落ちたら正典から再注入して追いコミット。二台衝突は claim（`{ID}_v14g`）＋リモート書き換え済み検知で回避。レシピ正典＝`docs/tx-v12.2.1-inline-lock.md` §v14／プロンプト＝`prompts/v14-gist-headless.md`（GIST 外の旧法記述は直さず `logs/v14g-findings.md` へ記録） | `scripts/v14-gist-runner.ps1` | **過渡＝残件ゼロ（完遂）で「該当なし」SKIP＝自然消滅** |
| **D** | §v15 DEDUP（罠枠＝「1語差し替えで裏返る」隣接命題＋📐比較表・記述カードの重複削減・2026-09-22 新設） | **§v15 未適用（罠枠に `data-v15` が無い）の v13 `_lex`**（設置時点＝1,002 本：刑法299・刑訴333・民法227・民訴143）を、G と同じく**仕事のある科目へ均等に配る**（ラウンドロビン・`-MaxD` 既定10本／科目内は若番順／「TJR処理 刑訴」で寄せられる）。ランナーが ①決定論の土台 `scripts/tx-v15-dedup.py base`（📌POINT／GIST🖼イメージ面／BASIS「本問への帰結」／条文操作末尾の結論文の削除・CSS 同期）→ 単独 commit ②headless（Opus 5 固定・エフォート low）が JSON 仕様（罠・比較表・フック・判定・転用）を執筆 → `tx-v15-dedup.py apply` ③`check`（構造・禁止語・表 4×4・正誤表との複製一致）＋`scope --spec`（HEAD と比べ許可領域以外が不変・罠枠が仕様どおり）＋`css --check`＋validate-tx-core＋check-tx-lex-engine（当該ファイルだけ）を全部 PASS したときだけ commit/push（FAIL はロールバック・同一問題2回で ESCALATE・連続3件で打ち切り・基盤障害は exit 2）。対象判定の単一情報源＝`tx-v15-dedup.py pending`。二台衝突は claim（`{ID}_v15d`）＋リモート適用済み検知（`data-v15="1"`）。レシピ正典＝`docs/tx-v12.2.1-inline-lock.md` §v15／プロンプト＝`prompts/v15-dedup-headless.md` | `scripts/v15-dedup-runner.ps1` | **過渡＝残件ゼロ（完遂）で「該当なし」SKIP＝自然消滅** |
| **I** | §v16 解く前の🔰導入（初見で見当がつかないときだけ開く問題単位の案内・2026-10-14 新設） | **🔰導入（`details.tx-intro`）が未設置のインライン周回 `_lex`**（設置時点＝1,089 本：刑法354・刑訴141〔001〜141〕・民法227・民訴343・商法24。刑訴142〜334 はセッションで適用済み）を、D と同じく**仕事のある科目へ均等に配る**（ラウンドロビン・`-MaxI` 既定10本／科目内は若番順／「TJR処理 刑訴」で寄せられる）。headless（Opus 5 固定・エフォート low）が JSON 仕様（何の話／使う道具／読む順番）を執筆 → `scripts/tx-intro.py apply` → ランナーが `check`（置き場所・禁止語・組版・CSS・ナビのヒント）＋`scope --spec`（HEAD と比べ導入・CSS 区画・ナビのヒント以外が不変）＋`css --check`＋validate-tx-core＋check-tx-lex-engine（当該ファイルだけ）を全部 PASS したときだけ commit/push（FAIL はロールバック・同一問題2回で ESCALATE・連続3件で打ち切り・基盤障害は exit 2）。対象判定の単一情報源＝`tx-intro.py pending`。二台衝突は claim（`{ID}_v16i`）＋リモート適用済み検知（`class="tx-intro"`）。新規生成（T）の `_lex` も未設置ならここで後付けされる。レシピ正典＝`docs/tx-v12.2.1-inline-lock.md` §v16／プロンプト＝`prompts/v16-intro-headless.md` | `scripts/v16-intro-runner.ps1` | **過渡＝残件ゼロ（完遂）で「該当なし」SKIP＝自然消滅** |

- **執筆モデル＝Opus・エフォート low**（2026-12-09 ユーザー指示「司法試験の方はとりあえずできればいいので Opus で」・いちばん低いエフォート）。
  全ランナーの headless が `claude -p --model claude-opus-5[1m] --effort low`（付随 Q・S・G・D・I は `claude-opus-5`）で起動する。
  `-Effort` を持つランナー（`tx-v13-runner`・`v13q`・`v13v`・`v14-gist`・`v15-dedup`・`v16-intro`）は引数で一時的に変えられる
  （例 `scripts/tx-v13-runner.ps1 -Subject 刑 -Effort medium`）。`jx-batch-runner`・`rx-arb-backfill`・`tts-2tier-regen` はモデルと同じく直書き。
  環境変数 `CLAUDE_CODE_EFFORT_LEVEL` があると `--effort` よりそちらが勝つので設定しない。司法書士（shoshi-exam）は逆で最新の Fable・xhigh。
- **同時起動＝1号令で F→T→J→R→Q→S→G を順に自動実行**（1作業ツリーで並行すると git commit/push が衝突する実害が
  記録済み＝`feedback_jx_concurrent_batch_gate_collision`／`feedback_shared_workdir_agent_collision`。よって直列。
  真の並列が要るときは各 PC で番号帯を分ける or 別 worktree で回す）。「1回叩いて放置」を満たす。
  **「修復と新規生成の同時並行」（2026-07-24 ユーザー指示）は「1 号令の中で F と T/J/R の両方が自動で進む」
  形で実現**（プロセス並列は上記 git 衝突実害により不採用）。
- **号令なら指定外も当然に処理（番号ピン方式）**：番号指定は「そのストリームだけ範囲固定」で、他は止めない。
  例「**TX355 を TJR処理**」→ T は 355 固定・**J と R は通常どおり最若番から**。1ストリームだけ回したい時（旧・
  短縮形「TX 355-360 処理」）は `-Only T` を付ける。
- **科目検知順（ユーザー指示・フォルダ番号順とは別）**：**①刑法 ②刑事訴訟法 ③民法 ④民事訴訟法 ⑤商法
  ⑥憲法 ⑦行政法**。**T・J・R がストリーム別に独立に**この優先順で「そのストリームに仕事のある科目」を自動充当する
  （2026-07-18 ユーザー確定。例：T=刑法が尽きたら刑訴へ・R=刑法・J=刑法に無ければ刑訴へ）。`-Subject` 明示時は
  その科目を最優先し、そのストリームに仕事が無ければ優先順の残りへフォールスルー。**R は過渡ストリーム＝全科目を
  遡って欠番が無ければ「該当なし」スキップが正常**（無理に仕事を探さない・ユーザー確認 2026-07-18）。
- **バッチ単位固定（2026-07-18 ユーザー確定）**：1バッチ＝ **T:12問 / J:3問 / R:3問**（TJR 既定値）。回数は
  ユーザーが「TJRを○バッチ」で指示（`-Batches N`・バッチ間も直列・毎バッチ科目を再解決＝尽きた科目から次へ自動で
  移る）。勝手なチャンク拡大・自動完遂ループは禁止（`feedback_tjr_batch_unit_fixed`）。
  **F の単位（2026-07-24）**：修復再生成は 1バッチ **TX:3問（`-MaxF`）／JX:1問（`-MaxFJx`）**まで・回収コミット
  （再生成しない git 回収）は件数無制限（安価なため）。F は検出があるときだけ動く＝通常はゼロコスト。
- **科目差の自動処理**：`inputs` に対象が無いストリームは自動でスキップ（例：民法は現状 TX 入力ゼロ→T は 0 件で
  即スキップ、J のみ走る）。刑法は過去帯の欠番補完（R）が主役、刑訴は TX 入力 334 件で T が主役。

## コマンド（号令→実コマンド）

```powershell
# TJR処理（1バッチ＝T12/J3/R3・科目は T/J/R ストリーム別に優先順で自動充当）
pwsh -NoProfile -File scripts/patterns/TJR.ps1

# TJRを3バッチ処理（直列・毎バッチ科目を再解決）
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Batches 3

# TJR処理 刑訴（刑訴を最優先・そのストリームに仕事が無ければ優先順へフォールスルー）
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 刑訴

# 番号ピン（そのストリームだけ固定・他は通常）：TX355 を作りつつ J/R は通常
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 刑訴 -TxFrom 355 -TxTo 355
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 民 -JxFrom 5 -JxTo 5

# 1ストリームだけ（旧・短縮形「TX 355-360 処理」「JX 1-10 処理」）＝-Only を付ける
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 刑 -Only T -TxFrom 355 -TxTo 360
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 民 -Only J -JxFrom 1 -JxTo 10

# Q（§v13q 特別枠）だけ回す／件数を変える／止める
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only Q            # 10本だけ処理
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only Q -MaxQ 20   # 件数変更
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -SkipQ             # 通常TJRからQを外す

# S（§v13v ものがたり特別枠）だけ回す／件数を変える／止める（科目は民法→刑法の優先順）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only S            # 10本だけ処理（民法優先）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only S -MaxS 20   # 件数変更
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -SkipS             # 通常TJRからSを外す
pwsh -NoProfile -File scripts\v13v-runner.ps1 -Subject 刑法 -DryRun # 科目指定で対象確認
pwsh -NoProfile -File scripts\v13v-runner.ps1 -Rewrite -Subject 刑訴 -DryRun # 旧型（出題構造型）の残件を確認
pwsh -NoProfile -File scripts\v13v-runner.ps1 -Rewrite -MaxProblems 10        # 旧型を新型へ書き直す
# ※通常の「TJR処理」でも毎バッチ末尾で自動的に10本ずつ消化される（完遂まで）

# G（§v14 THE GIST ストーリー型の付随）だけ回す／件数を変える／止める（科目へ均等配分）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only G            # 10本だけ処理（刑法・刑訴・民法・民訴へ均等）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only G -Subject 刑訴 # いま学習中の科目へ寄せる
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -SkipG             # 通常TJRからGを外す
pwsh -NoProfile -File scripts\v14-gist-runner.ps1 -DryRun         # 今バッチの対象を確認
python -X utf8 scripts\tx-gist-story.py pending                   # 残件数（科目別）
# ※通常の「TJR処理」でも毎バッチ末尾（S の後）で自動的に10本ずつ消化される（完遂まで）

# D（§v15 DEDUP＝罠枠の比較表化の付随）だけ回す／件数を変える／止める（科目へ均等配分）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only D            # 10本だけ処理（仕事のある科目へ均等）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only D -Subject 刑訴 # いま学習中の科目へ寄せる
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -SkipD             # 通常TJRからDを外す
pwsh -NoProfile -File scripts\v15-dedup-runner.ps1 -DryRun        # 今バッチの対象を確認
python -X utf8 scripts\tx-v15-dedup.py pending                    # 残件数（科目別）
# ※通常の「TJR処理」でも毎バッチ末尾（G の後）で自動的に10本ずつ消化される（完遂まで）

# I（§v16 解く前の🔰導入の付随）だけ回す／件数を変える／止める（科目へ均等配分）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only I            # 10本だけ処理（仕事のある科目へ均等）
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -Only I -Subject 刑訴 # いま学習中の科目へ寄せる
pwsh -NoProfile -File scripts\patterns\TJR.ps1 -SkipI             # 通常TJRからIを外す
pwsh -NoProfile -File scripts\v16-intro-runner.ps1 -DryRun        # 今バッチの対象を確認
python -X utf8 scripts\tx-intro.py pending                        # 残件数（科目別）
# ※通常の「TJR処理」でも毎バッチ末尾（D の後）で自動的に10本ずつ消化される（完遂まで）

# 修復だけ（F単独＝監査→回収コミット→修復再生成。新規生成はしない）
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Only F

# 監査だけ手で見る（read-only・TJR を介さず直接）
python scripts/tjr-audit.py

# チャンク数の調整・検出のみ
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 刑訴 -MaxTX 20
pwsh -NoProfile -File scripts/patterns/TJR.ps1 -Subject 刑訴 -DryRun     # 各エンジン＋F監査の検出だけ
```

### 号令の言い回し（チャット）
- 「**TJR処理**」「**TJRを1バッチ**」→ 1バッチ（T12/J3/R3）・科目はストリーム別に優先順で自動充当。
- 「**TJRを3バッチ処理**」→ `-Batches 3`（直列・毎バッチ科目再解決）。
- 「**TJR処理 刑訴**」→ 刑訴を最優先（仕事の無いストリームは優先順へフォールスルー）。
- 「**TX355 を TJR処理**」→ `-TxFrom 355 -TxTo 355`（T=355固定・**J/R は通常**）。
- 「**JX5 を TJR処理**」→ `-JxFrom 5 -JxTo 5`（J=5固定・**T/R は通常**）。
- 「**TJR処理 刑（Rだけ）**」→ `-Only R`。
- 「**TX 355-360 処理**」（TXだけ）→ `-Only T -TxFrom 355 -TxTo 360`。
- 「**JX 1-10 処理**」（JXだけ）→ `-Only J -JxFrom 1 -JxTo 10`。
- 「**修復だけ**」「**エラー品を直して**」→ `-Only F`（F は通常の「TJR処理」にも毎バッチ自動で入っている）。
- 「**TJR処理 司法書士**」→ bar-exam ではなく **shoshi-exam の TJR** を回す（次の節）。

## 司法書士（shoshi-exam）の TJR を回す合言葉（2026-10-21 ユーザー指示）

司法書士の教材は別リポジトリ shoshi-exam で作り、TJR もそちらに別の `scripts/TJR.ps1`（F＝修復／T＝択一 STX／R＝さかのぼり／
H＝ひな形 HX／K＝記述式 KX）がある。号令の語がどちらも「TJR処理」なので、**bar-exam のセッションでは「TJR処理 司法書士」と
言われたときだけ shoshi-exam の TJR を回す**。「司法書士」の付かない「TJR処理」は従来どおり bar-exam の TJR。
shoshi-exam のフォルダで開いたセッションの「TJR処理」は最初から shoshi-exam の TJR なので、合言葉は要らない。

> **休止中（2026-12-12 ユーザー指示「TJR処理について、司法書士関連を休止して」）**：shoshi-exam の TJR は全ストリーム休止中
> （単一情報源＝shoshi-exam の `scripts/tjr-paused.json`）。休止中に合言葉を言われても起動せず、休止中であることを伝える。
> 再開はユーザーが言ったときだけ（`pausedStreams` から外す）。下の表とコマンドは再開後のために残す。

| 号令（bar-exam のセッション） | 実コマンド（`<shoshi-exam>\scripts\TJR.ps1` に付ける引数） |
|---|---|
| 「TJR処理 司法書士」 | （引数なし）＝1 バッチ |
| 「TJRを3バッチ処理 司法書士」「司法書士のTJRを3バッチ」 | `-Batches 3` |
| 「TJR処理 司法書士 不登」 | `-Subject 不登`（不登を最優先・仕事が無ければ作成順の次の科目へ） |
| 「TJR処理 司法書士 STXだけ」 | `-Only T` |
| 「TJR処理 司法書士 HXだけ」／「KXだけ」 | `-Only H` ／ `-Only K` |
| 「商登KX2 を TJR処理」 | `-Only K -Subject 商登 -KxFrom 2 -KxTo 2` |
| 「TJR処理 司法書士 修復だけ」 | `-Only F` |
| 「TJR処理 司法書士 検出だけ」 | `-DryRun` |

- **「司法書士」が無くても shoshi-exam 側とみなす号令**：司法書士にしかない科目名・系列名（不登・商登・民執・民保・供託・書士／
  STX・HX・KX）が入っているとき。民法・刑法など両方にある科目名だけのときは bar-exam 側。
- **科目キーの読み替え**：shoshi-exam の `-Subject` は同リポジトリ `scripts/subjects.json` の prefix（民・商・刑・憲・民訴・民執・
  民保・書士・供託・不登・商登）。「民法」→`民`、「会社法」「商法」→`商`、「刑法」→`刑`、「憲法」→`憲` に読み替える。
  bar-exam の `刑訴`・`行政` は司法書士に無い。
- **場所**：`<shoshi-exam>` は bar-exam の本体チェックアウトと同じ親フォルダにある `shoshi-exam`
  （xnrg2 PC＝`C:\Users\xnrg2.DESKTOP-5664QR6\shoshi-exam`）。shoshi-exam の TJR.ps1 は自分の置き場所からリポジトリを決めるので、
  絶対パスで叩けば bar-exam の worktree からでも動く。見つからなければ場所をユーザーに聞く（推測で clone しない）。
- **起動前の確認**：shoshi-exam のランナーは `HEAD:master` へ push する。shoshi-exam のチェックアウトが `master` で、
  未コミットの変更が無いことを確かめてから起動する（違えば起動せずに報告する）。時間がかかるのでバックグラウンドで走らせる。
- 1 バッチの単位・ストリーム・休止の有無は shoshi-exam の `docs/run-patterns.md` が正典（2026-10-21 時点で 1 バッチ＝
  T:12問／R:3問／H:3類型／K:1問／F:修復3問）。bar-exam の `scripts/tjr-paused.json` は shoshi-exam には効かない。

```powershell
# TJR処理 司法書士（xnrg2 PC の例）
pwsh -NoProfile -File C:\Users\xnrg2.DESKTOP-5664QR6\shoshi-exam\scripts\TJR.ps1
# TJR処理 司法書士 不登
pwsh -NoProfile -File C:\Users\xnrg2.DESKTOP-5664QR6\shoshi-exam\scripts\TJR.ps1 -Subject 不登
```

## エンジン（内部・直接は叩かない）

| エンジン | 役割 | 備考 |
|---|---|---|
| `scripts/tx-v13-runner.ps1` | T・R の TX 生成（v13 公式のみ＝`_lex` は作らない・validate-tx-core 検証・作成日時スタンプ・各問 commit/push）＋F の TX 修復再生成（`-RepairIds '60,125'`＝T/R の検出をバイパスして番号直指定・REGEN 上書き） | headless prompt＝`prompts/new-tx-headless-v13.md`（手順正典は `.claude/commands/new-tx.md`） |
| `scripts/jx-batch-runner.ps1` | J の JX 生成（副産物 RX/TREE/ARIADNE・TTS台本・deploy・finalize・hooks・keep-awake）＋F の JX 修復再生成（`-RepairNumbers '5'`＝SKIP_EXISTS を突破・既存破損 HTML は `logs/jx-repair-backup/` へ退避し生成空振り時は自動復元） | TJR から `-SkipAudio -Finalize` で呼ばれる。多数の常駐スクリプトが依存するため温存 |
| `scripts/tjr-audit.py` | F の検出器（read-only 基本）。公式欠落／途切れ／プレースホルダー残骸／サイズ異常／未コミット残骸（検証PASS=回収コミット候補・FAIL=再生成候補）／JX 副産物欠落（報告のみ）を JSON で TJR へ渡す。`--fix-safe` 時のみ G66/G69 限定で `tx-sysmap-fit.py` を実行 | 直接叩いてもよい（`python scripts/tjr-audit.py`＝人間向けサマリ表示・exit 1=修復対象あり） |

> **廃止済み（呼ばない）**：`scripts/patterns/{TX-MARCH,TX-PICK,JX}.ps1`（TJR へ転送するだけの deprecation スタブ）。
> `scripts/night-batch-runner.ps1` は v10 GOLD-SKELETON 専用で TX 生成からは引退（`tx-v13-runner.ps1` が後継）。
> Windows スケジュールタスク（`register-night-batch-tasks.ps1`）がまだ night-batch を指す場合は TJR/tx-v13 へ
> 貼り替える（未整理なら旧 v10 を叩き続けるので注意）。

## 既存展開の配り方（仕事のある科目へ均等に配る・2026-08-31 ユーザー指示）

> **正典改定を既存ファイルへ後追い展開するとき、対象の選び方はこの一本に統一する。**
> S ストリームだけの話ではなく、**以後の「既存分の修正依頼」全般に適用する考え方**とする。

### 既定：ラウンドロビン（設定不要・維持不要）

1 バッチ分（既定 10 本）を、**仕事のある科目へ 1 本ずつ順に配って**埋める。科目内は若番順。
科目が尽きたら飛ばして次へ回るので枠は余らない（残り 1 科目なら全枠がそこへ行く）。

**なぜこれか**：学習は全教科を順に回して一巡したらまた戻る、という形で進む。であれば
**どの科目も同じペースで改訂されている**のが最も都合がよい。戻ってきたときに、どの科目も
等しく手が入っているからである。

**なぜ「学習の進度」を設定に書かないか**：一度は
`$LearnedUpTo = @{ '刑訴' = 74 }` のように学習の区切りを設定へ持たせたが、これは
**①学習が進むたび人が書き換えないと実態とズレる**（ズレても何のエラーも出ない）
**②一巡すると全科目が「学習済み」になり区切り自体が消える**、という 2 点で運用に合わない。
維持されない設定は、無いほうが安全である。

### 優先枠（尽きれば自然消滅する先取り・2026-10-08 ユーザー指示）

S ランナー冒頭の `$PriorityRanges` に範囲を挙げると、その範囲の未執筆をラウンドロビンより先にバッチへ詰める
（範囲内は若番順・余った枠はラウンドロビン）。現在＝**刑訴TX189 以降**（CONTEXT 帯が 1 行も無い帯。ユーザー指示
「189以降の帯なしの分から TJR で優先処理して」）。号令に科目名を添える必要はない。

上の「学習の進度を設定に書かない」と矛盾しないのは、**範囲の未執筆が尽きればこの行は何も選ばなくなり、
放置しても実態とズレないから**（効果ゼロに戻るだけ・書き換え不要）。外したいときは `-NoPriority`。

### いま学習中の科目へ寄せたいとき

号令に科目名を添えるだけ ── 「**TJR処理 刑訴**」。これで S もその科目だけを流す。
（2026-08-31 以前は TJR の `-Subject` が S へ渡っておらず、この号令が S にだけ効いていなかった。
`$SSubjectMap` で TJR の短縮キー（刑/民/…）を S のキー（刑法/民法/…）へ写像して繋いだ。）
番号を狙い撃ちするときは `-FromNumber` / `-ToNumber`。

### 新規生成（T/J/R）とは別系統

新規生成の科目検知順は従来どおり **①刑法 ②刑事訴訟法 ③民法 ④民事訴訟法 ⑤商法 ⑥憲法 ⑦行政法**
（本ページ冒頭）で、こちらは「そのストリームに仕事のある科目」を優先順で 1 つ選ぶ方式のまま。
均等配分にしているのは**既存ファイルへの展開（S）**だけである。

### 修正依頼を受けたときの型

正典改定そのものの進め方は `docs/canonical-revision-migration-playbook.md` が正典。要約すると
①gold を 1 本作って型を承認してもらう ②土台（CSS/エンジン）は決定論ツールで一括伝播する
③**内容の執筆はラウンドロビンで消化する** ④再発防止の機械ゲートを足す、の 4 段。

## R（さかのぼり＝欠番補完）の対象判定

> **【2026-10-18 ユーザー指示】TX は公式のみ（二系統廃止）。** T・R・F は公式（`outputs/000_TX`）だけを作り、
> `_lex`（`outputs/ux/000_TX`）は作らない。既存 `_lex` はそのまま残す（G/D/I 等の付随ストリームが従来どおり扱う）。
> Lexia は `_lex` の無い問題を公式から問題単位で取り込む（`filterLexiaImportable` の既存フォールバック）。
> これに伴い、旧 (a)＝旧版 `_lex`（v13 でない）を PDF から作り直す処理を廃止した。

- **欠番補完（2026-07-18 追加）**＝`公式の最大既存番号以下`で **PDF あり・公式 HTML なし**の番号（過去帯の
  未生成穴）。**T との境界は「公式最大番号」**＝T はその先（フロンティア前進）だけを扱うため、
  同一科目で T と R が同じ番号を同一バッチに二重処理することは構造上ない。欠番帯を明示処理したい時は
  R をピン（`-RFrom`/`-RTo`）する（T ピンはフロンティア外の番号を拾わない）。R は欠番解消で対象が尽きて自然消滅する（該当なし=正常）。
- 方式は **PDFから完全新規生成**（決定論 recanon ではない・ユーザー選択 2026-07-04）。既存 HTML を template 起点にせず
  GENESIS-CARD から作る。

## F（修復＝エラー品・未完成品の回収）の対象判定と安全設計（2026-07-24 新設）

**動機**：T/J/R は「出力ファイルが存在するか」で対象を決めるため、生成が途中で死んだ／validate ERROR で
commit されずに残った HTML は、**存在するだけで** T（`Test-Path` SKIP）・R（公式ありで SKIP）・
J（`SKIP_EXISTS`）の全てから不可視＝**未完成のまま永久放置**になる構造穴があった。
F はこの「事故の残骸」を毎バッチ検出して回収する常設の安全網（ユーザー指示 2026-07-24）。

- **検査スコープはインシデント（事故の残骸）に限定**：①TX 公式欠落（`_lex` だけあって公式が無い。公式のみ・
  `_lex` なしは正常。既存 `_lex` 側だけの不具合は TJR が `_lex` を作らないので**再生成せず報告のみ**＝2026-10-18） ②途切れ（末尾 `</html>` なし）
  ③プレースホルダー残骸（`{{SLOT}}`）④サイズ異常（30KB 未満）⑤未コミット残骸（`git status` dirty）
  ⑥JX 副産物欠落（**検出・報告のみ**＝修復は ②-verify／`rx-arb-autofill` の領分）。
  **コミット済み・構造健全なファイルへ最新ゲート（G70 等）を遡及適用する再監査はしない**
  （旧作の後付けゲート違反は「TJR 付随で消化」＝R の領分・ユーザー方針 2026-07-14/18 のまま）。
- **修復の振り分け**：未コミット残骸は該当検証（validate-tx-core／check-tx-lex-engine／
  check-lex-oxgrid-integrity／validate-jx）を通し、**PASS→回収コミットのみ（再生成しない＝安価）／
  FAIL→修復再生成**。構造破損（①〜④）は入力（TX=PDF・JX=PDF＋逐語）が残っていれば**修復再生成**、
  無ければ report-only（`[F-SKIP-NOPDF]`・Drive 復元後に再対象化）。
- **生成中ガード**：関連ファイルの最終更新が 45 分以内なら「in-flight（生成中の可能性）」として
  今回はスキップ（並行する手動セッション等の書きかけを事故と誤認しない）。
- **再試行の上限＝ESCALATE**：台帳 `logs/tjr-repair-ledger.json`（PC ローカル）で試行を数え、
  **同一問題 2 回失敗で自動再試行を停止**し `logs/tjr-repair-report.md` へ ESCALATE 記録（手動対応待ち）。
  無限再生成でトークンを溶かさない（省エネ規律）。修復が完了して監査から消えれば台帳エントリは自動削除。
- **決定論修復の優先**：validate 失敗が G66/G69（体系マップ幾何）だけなら `tx-sysmap-fit.py`（冪等・
  本文不変）で直して再検証＝claude -p を使わない（`--fix-safe`）。
- **T/R との二重処理なし**：F が直る前に他ストリームが同番号を拾うことはない（破損品は T/R から不可視・
  直列実行・修復完了後は通常の SKIP 判定に戻る）。

## 二台同時 TJR の衝突対策（claim 予約・first-push-wins・2026-07-27）

**背景**：T/J/R の対象選定は決定論的（T=フロンティア最若番・R=旧版番号順・J=未生成最若番）なので、
2 台が同時に TJR を始めると**同じ問題を選び**、生成 20〜35 分（JX は 1〜2 時間）を二重消費した上で
push が衝突する。さらに旧実装は push 衝突時の素の `pull --rebase` が同一ファイル add/add で**途中停止
したまま次問へ進み、以降の全 commit が unmerged paths で失敗する連鎖**があった。対策は三層：

1. **claim 予約（`scripts/tjr-claim.ps1`・T/J/R/F 全ストリーム）**：各問の生成前に
   `locks/claims/{問題ID}.json`（PC名・UTC時刻・ストリーム・TTL）を commit→push して番号を原子的に
   予約する（GitHub の push 直列化を分散ロックに使う）。先取りされていたら `[SKIP-CLAIMED]`、
   リモートに成果物が既に在れば `[SKIP-REMOTE]` で**次候補へ繰り上げ**（着手数 quota は維持＝
   2 台が交互に番号を取り合って前進する。例：A が 49 を取れば B は 50 へ）。
   - **解放**：TX は完成 commit に claim 削除を同梱（1 push で完結）。JX は ⑦ finalize の commit に同梱。
     生成/検証失敗時は明示解放（`Release-TjrClaim`）。
   - **TTL**：TX=150 分／JX=600 分（バッチ全体を覆う）。**失効 claim は他 PC が引き継ぎ可**＋TJR が
     毎バッチ先頭で掃除（`Clear-TjrStaleClaims`）＝クラッシュした PC が番号を永久占有しない。
   - **オフライン**：リモート到達不可なら予約なしで続行（単機運転を止めない。最終網は下記 2）。
2. **安全 push（`Invoke-TjrSafePush`・first-push-wins）**：push 拒否 → `pull --rebase -X ours`
   （rebase 中の ours=upstream＝**同一ファイル衝突はリモート先着版を採用・自分の commit は空化して
   自動 drop**）→ 再 push。`-X` で解決できない競合（claim の modify/delete 等）は必ず
   `git rebase --abort` で復帰して commit をローカル保持＝**rebase 途中放置の禁止**（連鎖 commit
   失敗の根絶）。置換済みの push 経路＝tx-v13-runner／TJR-F（回収コミット）／jx-finalize ③／
   rx-arb-autofill。起動時・毎バッチ頭にも同追随（`Sync-TjrRepo`）を入れ、pull を怠った側が相手の
   生成済み番号を「未生成」と誤認する事故経路も塞いだ。
3. **夜間タスクの時差**（`register-tjr-night-task.ps1 -StaggerMinutes`）：AUTO＝xnrg2 PC
   （DESKTOP-5664QR6）のみ +60 分（21:00→22:00 …）。同時刻起動そのものを減らす運用緩和
   （claim は保険に回る）。**反映には各 PC でタスクの再登録が必要**。

- 番号帯の手動分割（`-TxFrom/-TxTo` を PC で分ける旧運用）は**不要になったが併用可**（claim と両立）。
- F の「回収コミット」（未コミット残骸）はその PC のローカルにしか無いので claim 不要（push は安全 push）。
- ストリームの科目自動充当は claim を見ない＝両 PC が同科目を選ぶことはあるが、問題単位で交互に
  取り合うため二重生成にはならない。
- 検証：2 クローン＋bare リポジトリで claim 競走（add/add→先着勝ち）・同一成果物衝突（-X ours で
  先着版採用＋敗者 commit 自動 drop）・modify/delete（rebase 停止→abort 復帰）を実測確認済み。

## 音声（wav）の作り方 — AI Studio で手動（2026-06-06〜・変更なし）

- J（JX）は**台本（txt）まで**生成する。音声は**自動化しない**。各問の台本は
  `outputs/002_TTS/{科目}/{問題ID}/`（配置後は `…\A_重問耳トレ\N 科目\TTSファイル原本\{問題ID}\`）。
- これを **AI Studio（aistudio.google.com）で手動**に音声化し、wav を `…\A_重問耳トレ\N 科目\{問題ID}\` に置く。
  DL 時に台本の連番へリネーム（台本 `刑JX029-3.txt` → 音声 `29-3.wav`）。
- 旧・自動音声段（`jx-batch-runner.ps1 ⑤` / `tts/run-tts.ps1` / `generate_tts.py`）は残置するが TJR 経由では呼ばれない。

## 入力レイアウト

```
# TX
inputs/000_TX/{科目}/NN.pdf                       （フラット・科目フォルダ 00N_科目）
# JX
inputs/001_JX/{科目}/重問PDF/NN.pdf
inputs/001_JX/{科目}/講義逐語/{科目}_重問逐語NN.txt
```

## 入力の共有（PC 間セットアップ・Drive が唯一のチャネル）

**入力 PDF と講義逐語は `.gitignore` 対象**（2026-07-09 方針転換・CLAUDE.md §4-5-bis）なので、
`git pull` では降りてこない。**新しい PC／未取込の科目では、まず Drive から取り込まないと
TJR-T・TJR-J が「該当なし」で永久にスキップされる**（実害＝xnrg2 PC で民法以降の T/J が
ずっと空振り・2026-08-15 に導線を新設して解消）。

**入力の共有は Drive の往復 2 本で成り立つ。分割した PC は必ず「送り」も回す（2026-09-06）：**

| 向き | スクリプト | いつ回すか |
|---|---|---|
| ローカル → Drive（**送り**） | `scripts/tx-push-inputs-to-drive.ps1` | 一括 PDF を分割した直後（分割した PC で） |
| Drive → ローカル（受け） | `scripts/tx-pull-inputs-from-drive.ps1` | 新しい PC／未取込の科目で |

**2026-08-15 に受け（pull）だけを作り、送り（push）を作らなかったのが原因で再発した**：
OWNER PC が民法〜憲法を分割してもローカルに溜まるだけで Drive は空のまま＝xnrg2 PC は
pull しても取り込むものが無く、TJR-T が全科目「該当なし」だった（2026-09-06 特定・
同日 2,417 件／985MB を送って解消）。**分割したら送る**までが 1 セット。

```powershell
# 分割した PC で（ローカル → Drive）
pwsh -NoProfile -File scripts/tx-push-inputs-to-drive.ps1 -DryRun   # 何が上がるか確認
pwsh -NoProfile -File scripts/tx-push-inputs-to-drive.ps1           # 全科目
```

送りも受けと同じ規律＝**ステム全体が数字の 1問1PDF だけ**を配り、分割前の原本は既定で配らない
（`-IncludeSource`）。**既存の Drive ファイルは上書きせずスキップ・Drive 側の余剰は絶対に消さない**
（一方向・`/MIR` ではない）。分割来歴 `_分割一覧.md` は軽いので既定で同送する。

**入力欠落は TJR が起動時に名指しする（2026-09-06）：** 入力が 1 件も無い科目は
T/R の『該当なし』と見分けが付かず、xnrg2 PC では原因不明のまま空振りが続いた。
TJR は起動時にプリフライトを走らせ、`[入力欠落] TX の 1問1PDF が 0 件の科目: …` と
取り込みコマンドを出す（TX・JX 両方）。**この行が出たら仕事が尽きたのではなく入力未取込**。

```powershell
# TX 入力（1問1PDF）: Drive「1 TX_短 答\{00N_科目}\抽出PDF\」→ inputs\000_TX\{00N_科目}\
pwsh -NoProfile -File scripts/tx-pull-inputs-from-drive.ps1            # 全科目
pwsh -NoProfile -File scripts/tx-pull-inputs-from-drive.ps1 -Subject 民
pwsh -NoProfile -File scripts/tx-pull-inputs-from-drive.ps1 -DryRun    # コピーせず確認

# JX 入力（重問PDF＋講義逐語）: Drive「2 JX_論 文\{00N_科目}\{重問PDF,講義逐語}\」→ inputs\001_JX\…
pwsh -NoProfile -File scripts/jx-pull-inputs-from-drive.ps1            # 全科目
pwsh -NoProfile -File scripts/jx-pull-inputs-from-drive.ps1 -Subject 民
```

- どちらも **Drive マウント先を自動検出**・**既存ファイルはスキップ（冪等・ローカル優先）**・
  **一方向（Drive→ローカル・ローカルの余剰は消さない）**。上書きは `-Force`。
- TX 側は **ステム全体が数字の 1問1PDF だけ**を取り込む。分割前の原本
  （`2026 短答過去問パーフェクト民法1.pdf` 等）は数字始まりでも取り込まない＝
  番号抽出 `^\d+` が 2026 を拾って `民TX2026` を生成する事故を防ぐため（原本は
  `-IncludeSource` で `_原本\` へ）。`抽出PDF` に 1問1PDF が無い科目で `別PDF` 等の
  別系統がある場合は件数だけ報告し、既定では取り込まない（番号体系不明のため・`-IncludeAlt`）。
- **Drive 側が未分割なら取り込むものが無い**（→ その場合は分割した PC で先に
  `tx-push-inputs-to-drive.ps1` を回す）。**2026-09-06 現在、TX は全 7 科目が Drive に揃っている**
  （刑法 445／刑訴 334／民法 769／商法 347／民訴 344／行政法 313／憲法 460＝計 3,012 問）。
- JX は取り込み後、`逐語-PDF対応表.md`（git 管理＝pull 済み）の番号規則で同番号ペアリングされる。

## 成果物の配置（J＝JX の ⑥ deploy・Drive＋repo ミラー）

JX バッチは末尾 ⑥ で成果物を **2 系統**へ自動配置する（`scripts/jx-deploy.ps1`）。

| 種別 | 配置先（`2 JX_論 文\` 以下） |
|---|---|
| JX HTML | `00N_科目\`（例 刑=`001_刑法`）※フラット |
| TTS 台本 txt | `A_重問耳トレ\N 科目\TTSファイル原本\{問題ID}\` |
| 音声 wav | `A_重問耳トレ\N 科目\{問題ID}\` |

- ① repo ミラー：`deploy\2 JX_論 文\…`（構造のみ git・実ファイルは `.gitignore`）
- ② Google Drive：`H:\マイドライブ\…\2 JX_論 文\…`（H: マウント時のみ）
- フォルダ作成：`pwsh -NoProfile -File scripts/jx-deploy.ps1 -InitAll`／配置停止：`-SkipDeploy`

## 備考

- 巨大プロンプトは **stdin パイプ**で `claude -p` に渡す（`-p 引数`渡しは PowerShell が壊す）。
- TX 各問は GENESIS-CARD を起点に v13 公式のみで生成（`_lex` は作らない＝2026-10-18）、JX 各問は ATHENA を複製→鋳造。
- HTML 成果物は生成＝コミットで永続化（CLAUDE.md §9）。作成日時スタンプは pre-commit フックが保険で刻む。

# TJR.ps1 — 大元の号令（TX新規＝T ／ JX新規＝J ／ TX欠番補完＝R ／ 修復＝F を1本で束ねる指揮者）
#
# 【全ストリーム休止・2026-12-22 ユーザー指示「TJRの号令を当分の間、司法試験・司法書士試験関連は停止して、賃管・宅建関連を生成するようにして」】
#   bar-exam の TJR は全ストリーム（F・T・J・R・Q・S・G・D・I）を休止中。休止の単一情報源＝scripts\tjr-paused.json の pausedStreams。
#   載っているストリームは -Only で名指ししても動かない（F・T・R も同じ。一時的に動かすときだけ -IgnorePause）。全部が休止なら、
#   号令は何も生成せず・何も commit せずに「休止中」と号令の回し先（fudosan-exam＝宅建・賃管の TJR）を表示して exit 0。
#   夜間タスク BarExam-Night-TJR もこのスクリプトを呼ぶだけなので、同じ表示で終わる。再開はユーザーの指示を受けてから同ファイルで。
#   以下の 2026-10-19 の注記は、F・T・J・R を外して元の状態（TX 公式と JX 本体だけ作る）へ戻すときのために残す。
#
# 【休止・2026-10-19 ユーザー指示】bar-exam の TJR は TX 公式と JX 本体だけを作る（F・T・J・R）。JX の副産物
#   （RX/TREE/ARIADNE/PERIPATOS）と _lex の付随（Q・S・G・D・I）は休止し、その分を shoshi-exam（司法書士の STX＋記述式）へ回す。
#   休止の単一情報源＝scripts\tjr-paused.json（pausedStreams＝ストリーム／pauseByproducts＝JX の副産物・jx-batch-runner が読む）。
#   休止中のストリームは -Only で指定しても動かない（一時的に動かすときだけ -IgnorePause）。再開は同ファイルから外す。
#
# 【位置づけ】2026-07-04 確定・ユーザー指示で旧パターン（TX-MARCH / TX-PICK / JX）を廃止し、
#   本 TJR を現行版の唯一の入口にする。TJR は「指揮者」であり、重い生成ロジックは持たない。
#   実生成は各エンジンへ委譲：
#     T（新規TX）    : scripts\tx-v13-runner.ps1              … フロンティア前進（公式最大番号より先）・公式のみ
#     R（さかのぼり）  : scripts\tx-v13-runner.ps1 -Regen      … 公式最大番号以下の欠番補完・公式のみ
#                        （2026-07-18「刑法58件未生成の分をR再生成と併せる」・T と番号集合が重ならない）
#   【TX は公式のみ・2026-10-18 ユーザー指示】二系統（公式＋Lexia 用 _lex）を廃止し、T・R・F は公式
#     （outputs/000_TX）だけを作る。_lex は作らない（既存 _lex はそのまま残し、G/D/I 等の付随ストリームが従来どおり扱う）。
#     Lexia は _lex の無い問題を公式から問題単位で取り込む。旧 R(a)（旧版 _lex の作り直し）は廃止。
#     J（新規JX）    : scripts\jx-batch-runner.ps1（内部エンジン）… JX＋副産物RX/TREE/ARIADNE＋台本
#     F（修復）      : scripts\tjr-audit.py（検出）＋各エンジンの修復モード（2026-07-24 新設・ユーザー指示
#                      「エラー品・未完成品を検出して新規生成と同時並行で修正」）。生成が途中で死んだ／
#                      validate ERROR で commit されず残った HTML は「存在する」ため T/J/R の対象検出から
#                      不可視＝永久放置になる構造穴があり、F が毎バッチ先頭で検出→回収する：
#                        ・検証PASSの未コミット残骸 → 回収 commit/push（再生成せず＝安価）
#                        ・公式欠落/途切れ/プレースホルダー残骸/検証FAIL → tx-v13-runner -RepairIds ／
#                          jx-batch-runner -RepairNumbers で PDF から修復再生成
#                        ・G66/G69 のみの失敗 → tx-sysmap-fit.py（決定論）で無料修復（--fix-safe）
#                        ・同一問題の修復 2 回失敗 → 自動再試行を停止し logs\tjr-repair-report.md へ
#                          ESCALATE（無限再生成でトークンを溶かさない・省エネ規律）
#                      修復対象ゼロなら数十秒の監査だけで即終了（F の常設コストはほぼゼロ）。
#
# 【バッチ単位固定・2026-07-18 ユーザー確定／2026-12-07 改定】1バッチ＝ TX 10問（T:7問＋R:3問）/ J:3問。ユーザーが
#   「TJRを○バッチ」と回数を指示する（-Batches N・バッチ間も直列）。勝手なチャンク拡大・
#   自動完遂ループは禁止（feedback_tjr_batch_unit_fixed）。
#   2026-12-07 ユーザー指示「1 バッチ＝TX 10・JX 3（＋shoshi-exam で STX 30・記述関連 5）」＝旧 T:12/J:3/R:3。
#   TX の合計枠＝-MaxTX＋-MaxR（既定 7＋3＝10）。片方の仕事が基本単位に足りない分は相方へ回す
#   （T が尽きたら R を 10 問まで・R が尽きたら T を 10 問まで＝Resolve-SharedQuota）。
#   番号ピン・-Only のときは融通しない（各ストリームの基本単位のまま）。
#
# 【科目はストリーム別に自動充当・2026-07-18 ユーザー確定】優先順（①刑法 ②刑事訴訟法 ③民法
#   ④民事訴訟法 ⑤商法 ⑥憲法 ⑦行政法）で、T・J・R **それぞれが独立に**「そのストリームに
#   仕事のある科目」を選ぶ（例：T=刑法が尽きていれば刑訴へ、R=刑法、J=刑法が尽きていれば刑訴へ）。
#   -Subject 明示時はその科目を最優先し、そのストリームに仕事が無ければ優先順の残りへフォールスルー。
#   R は過渡ストリーム＝全科目を遡って欠番が無ければ「該当なし」スキップで良い（ユーザー確認 2026-07-18）。
#
# 【号令なら指定外も当然に処理・2026-07-04 ユーザー指示】番号ピンは「そのストリームだけ範囲固定」で、
#   他ストリームは止めない。1ストリームだけ回したい時は -Only を付ける。
#
# 【同時起動＝直列】1作業ツリーで並行すると git commit/push が衝突する実害が記録済み
#   （feedback_jx_concurrent_batch_gate_collision / feedback_shared_workdir_agent_collision）。
#   よって F→T→J→R を直列・-Batches のバッチ間も直列。「同時並行」は
#   「1 号令の中で修復と新規生成の両方が自動で進む」ことで実現する（プロセス並列は上記実害により不採用。
#   真の並列が要るときは従来どおり二台 PC / 番号帯分け）。F を先頭に置くのは、放置品の回収を
#   新規生成より優先するユーザー方針（2026-07-24）と、破損公式が MaxOfficial を汚したまま
#   T のフロンティア判定へ入るのを防ぐため。
#
# 使い方（号令）:
#   「TJR処理」「TJRを1バッチ」   → pwsh -NoProfile -File scripts/patterns/TJR.ps1
#   「TJRを3バッチ処理」          → ... TJR.ps1 -Batches 3
#   「TJR処理 刑訴」              → ... TJR.ps1 -Subject 刑訴   # 刑訴優先・仕事の無いストリームは科目順へ
#   「TX60 を TJR処理」           → ... -TxFrom 60 -TxTo 60     # T=60固定・J/R=通常
#   「TX 60-71 処理」（Tだけ）     → ... -Only T -TxFrom 60 -TxTo 71
#   「JX 14-16 処理」（Jだけ）     → ... -Only J -JxFrom 14 -JxTo 16
#   修復だけ（F単独）             → ... -Only F
#   THE GIST ストーリー型の付随だけ → ... -Only G              # §v14・残件を科目へ均等配分（-MaxG 既定10）
#   §v15 DEDUP（罠＝比較表）の付随だけ → ... -Only D            # §v15・残件を科目へ均等配分（-MaxD 既定10）
#   §v16 解く前の🔰導入の付随だけ → ... -Only I                  # §v16・残件を科目へ均等配分（-MaxI 既定10）
#   検出だけ                      → ... -DryRun
#   休止を今回だけ無視して回す    → ... -IgnorePause（休止そのものを解くのは scripts\tjr-paused.json）
#
# 【G（§v14 THE GIST ストーリー型の付随・2026-09-17 新設）】ユーザー指示「残りの LEX は TJR の付随で処理して」。
#   旧型（1 段落）の 💡THE GIST が残る v13 `_lex` を、S と同じく仕事のある科目へ均等に配り、headless で
#   JSON 仕様を執筆 → scripts/tx-gist-story.py apply で組む（エンジン＝scripts\v14-gist-runner.ps1）。
#   合否はランナーが決定論で判定（構造 check／GIST 以外の不変を git と照合する scope／validate／engine）。
#   毎バッチ S の後に走る。残件ゼロで「該当なし」SKIP＝完遂で自然消滅する過渡ストリーム。
#
# 【I（§v16 解く前の🔰導入の付随・2026-10-14 新設）】ユーザー指示「刑訴LEX143から最後まで作成してマージ・他はTJRで」。
#   🔰導入（details.tx-intro）が未設置のインライン周回 `_lex` を仕事のある科目へ均等に配り、headless で仕様 JSON
#   （何の話／使う道具／読む順番）を執筆 → scripts/tx-intro.py apply で組む（エンジン＝scripts\v16-intro-runner.ps1）。
#   合否はランナーが決定論で判定（check／導入以外の不変を git と照合する scope／css／validate／engine）。
#   毎バッチ D の後に走る。新規生成（T）の _lex も未設置ならここで後付けされる。残件ゼロで「該当なし」SKIP。
param(
    [ValidateSet('','刑','刑訴','民','民訴','商','憲','行政')]
    [string]$Subject = '',        # '' = ストリーム別自動（優先順で仕事のある科目）／明示時は優先ピン＋フォールスルー
    [ValidateRange(1,99)]
    [int]$Batches = 1,            # 1バッチ＝TX10（T7＋R3）/J3。「TJRを3バッチ」= -Batches 3（直列）
    # 番号ピン（各ストリームを範囲に固定。未指定＝そのストリームは最若番から通常処理）
    [int]$TxFrom = 0, [int]$TxTo = 0,
    [int]$JxFrom = 0, [int]$JxTo = 0,
    [int]$RFrom  = 0, [int]$RTo  = 0,
    # 単一ストリームに限定（既定は空＝F/T/J/R 全部走る。「指定外も当然に処理」の既定を上書きしたい時だけ）
    [ValidateSet('','T','J','R','F','Q','S','G','D','I')]
    [string]$Only = '',
    [switch]$SkipJ,               # 「JX以外を処理」＝J だけ落として T と R を回す
    [switch]$SkipF,               # F（修復）を止める（既定は毎バッチ先頭で監査→修復）
    [switch]$SkipQ,               # Q（§v13q 付随・特別枠）を止める
    [switch]$SkipS,               # S（§v13v ものがたり付随・特別枠）を止める
    [switch]$SkipG,               # G（§v14 THE GIST ストーリー型の付随・特別枠）を止める
    [switch]$SkipD,               # D（§v15 DEDUP＝罠枠の比較表化・特別枠）を止める
    [switch]$SkipI,               # I（§v16 解く前の🔰導入の付随・特別枠）を止める
    [int]$MaxTX = 7,              # T の基本単位（ピン時は範囲全件）。TX の合計枠＝$MaxTX＋$MaxR（既定 10・2026-12-07 ユーザー指示・旧 T 12）
    [int]$MaxJX = 3,              # J の基本単位
    [int]$MaxR  = 3,              # R の基本単位。T・R の片方の仕事が足りない分は相方へ回す（Resolve-SharedQuota）
    [int]$MaxF  = 3,              # F の TX 修復再生成 上限/バッチ（回収コミットは無制限＝安価なため）
    [int]$MaxFJx = 1,             # F の JX 修復再生成 上限/バッチ（JX は 1〜2 時間/問のため既定 1）
    [int]$MaxQ  = 10,             # Q の基本単位（2026-07-28 ユーザー指示＝10個ずつ・完遂まで）
    [int]$MaxS  = 10,             # S の基本単位（仕事のある科目へ均等に配る・2026-08-31 ユーザー指示）
    [int]$MaxG  = 10,             # G の基本単位（§v14 THE GIST ストーリー型・科目へ均等配分・2026-09-17）
    [int]$MaxD  = 10,             # D の基本単位（§v15 DEDUP・科目へ均等配分・2026-09-22）
    [int]$MaxI  = 10,             # I の基本単位（§v16 解く前の🔰導入・科目へ均等配分・2026-10-14）
    [switch]$NoPush,
    [switch]$DryRun,
    [switch]$IgnorePause,         # scripts\tjr-paused.json の休止を今回だけ無視する（2026-12-22〜 全ストリーム休止中）
    [switch]$NoAutoPull,          # 起動時の Drive からの入力の自動補填（TX の 1問1PDF・JX の重問PDF／講義逐語）をしない
    [string]$ProjectRoot = ''
)

# === プロジェクトルート解決（patterns\ の2つ上）===
$DefaultProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = $env:BAREXAM_PROJECT_ROOT }
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = $DefaultProjectRoot }
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path

$TxRunner = Join-Path $ProjectRoot 'scripts\tx-v13-runner.ps1'
$JxRunner = Join-Path $ProjectRoot 'scripts\jx-batch-runner.ps1'
$QRunner  = Join-Path $ProjectRoot 'scripts\v13q-runner.ps1'
$SRunner  = Join-Path $ProjectRoot 'scripts\v13v-runner.ps1'
$GRunner  = Join-Path $ProjectRoot 'scripts\v14-gist-runner.ps1'
$DRunner  = Join-Path $ProjectRoot 'scripts\v15-dedup-runner.ps1'
$IRunner  = Join-Path $ProjectRoot 'scripts\v16-intro-runner.ps1'
$GistTool = Join-Path $ProjectRoot 'scripts\tx-gist-story.py'
$AuditTool = Join-Path $ProjectRoot 'scripts\tjr-audit.py'
$LogsDir = Join-Path $ProjectRoot 'logs'
$RepairLedger = Join-Path $LogsDir 'tjr-repair-ledger.json'   # F の再試行台帳（PCローカル・git外）
$RepairReport = Join-Path $LogsDir 'tjr-repair-report.md'     # ESCALATE / report-only の追記先

# === TJR claim ライブラリ（二台同時実行の衝突対策・2026-07-27）===
#   claim 予約＋安全 push（first-push-wins・rebase 途中放置の禁止）。正典 docs/run-patterns.md。
#   各エンジン（tx-v13-runner / jx-batch-runner）も dot-source するが、TJR 自身も
#   バッチ頭の Sync-TjrRepo / Clear-TjrStaleClaims / F の安全 push で使う。
. (Join-Path $ProjectRoot 'scripts\tjr-claim.ps1')

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# === 休止（単一情報源＝scripts\tjr-paused.json）===
#   pausedStreams に載っているストリームは -Only で名指ししても動かない（F・T・J・R も同じ・2026-12-22〜）。一時的に動かすときだけ -IgnorePause。
#   止めるためのスイッチなので、ファイルが壊れて読めないときは「全部休止」として扱う（壊れたら動く、にはしない）。
#   回すストリームが休止で 1 本も残らなければ、何も生成せず・何も commit せずにここで終わる。その前に pull だけして、
#   相手 PC が再開を push していれば拾う。バッチ頭の pull の後にも読み直す＝回している最中に届いた休止にも次のバッチから従う。
#   shoshi-exam の scripts\TJR.ps1 が 2026-12-12 に入れた仕組みと同じ。それまでの bar-exam は J・Q・S・G・D・I しか見ておらず、
#   F・T・R は pausedStreams に書いても止まらなかった（読めないときも「休止なしで続行」だった）。
$PauseFile = Join-Path $ProjectRoot 'scripts\tjr-paused.json'
$TjrStreamNames = @('F','T','J','R','Q','S','G','D','I')
$TjrStopped = @()            # この起動のあいだ止めたストリーム（基盤障害で止めた G・D・I。休止の読み直しで戻さない）
$Paused = @()                # 休止中のストリーム（Update-TjrRunFlags が入れる。F の JX 修復の見送りもここを読む）
$PauseByproducts = $false    # JX の副産物の休止（生成側は jx-batch-runner が同じファイルを読む。ここでは F の GAP 報告を抑えるだけ・-IgnorePause では変わらない）
function Get-TjrPause {
    $res = @{ Streams = @(); Since = ''; Reason = ''; Redirect = ''; Byproducts = $false }
    if (-not (Test-Path -LiteralPath $PauseFile)) { return $res }
    try {
        $j = Get-Content -LiteralPath $PauseFile -Raw -Encoding utf8 | ConvertFrom-Json -ErrorAction Stop
        if ($null -eq $j) { throw '中身が空' }
        $res.Byproducts = [bool]$j.pauseByproducts
        if ($IgnorePause) { return $res }
        $res.Streams  = @($j.pausedStreams | Where-Object { $_ } | ForEach-Object { ([string]$_).Trim().ToUpper() } | Where-Object { $_ -in $TjrStreamNames })
        $res.Since    = if ($j.since -is [datetime]) { $j.since.ToString('yyyy-MM-dd') } else { [string]$j.since }
        $res.Reason   = [string]$j.reason
        $res.Redirect = [string]$j.redirectTo
    } catch {
        if ($IgnorePause) { return $res }
        Write-Host "[休止] scripts\tjr-paused.json を読めない → 安全側で全ストリームを休止として扱う（-IgnorePause で無視）: $($_.Exception.Message)" -ForegroundColor Yellow
        $res.Streams = @($TjrStreamNames); $res.Reason = 'scripts\tjr-paused.json を読めない'
    }
    return $res
}
function Update-TjrRunFlags {
    # 今回の号令が回そうとするストリーム（-Only／-SkipX）から、休止中のものと、この起動で止めたものを落とす。
    $script:TjrPause = Get-TjrPause
    $script:Paused = @($script:TjrPause.Streams)
    $script:PauseByproducts = [bool]$script:TjrPause.Byproducts
    $want = [ordered]@{
        F = ($Only -eq '' -or $Only -eq 'F') -and (-not $SkipF)
        T = ($Only -eq '' -or $Only -eq 'T')
        J = ($Only -eq '' -or $Only -eq 'J') -and (-not $SkipJ)
        R = ($Only -eq '' -or $Only -eq 'R')
        Q = ($Only -eq '' -or $Only -eq 'Q') -and (-not $SkipQ)
        S = ($Only -eq '' -or $Only -eq 'S') -and (-not $SkipS)
        G = ($Only -eq '' -or $Only -eq 'G') -and (-not $SkipG)
        D = ($Only -eq '' -or $Only -eq 'D') -and (-not $SkipD)
        I = ($Only -eq '' -or $Only -eq 'I') -and (-not $SkipI)
    }
    $paused  = @($script:Paused)
    $stopped = @($script:TjrStopped)
    $script:TjrPausedHit = @($TjrStreamNames | Where-Object { $want[$_] -and ($_ -in $paused) })   # 回すはずだったが休止で落ちた分
    $script:runF = [bool]($want.F -and ('F' -notin $paused) -and ('F' -notin $stopped))
    $script:runT = [bool]($want.T -and ('T' -notin $paused) -and ('T' -notin $stopped))
    $script:runJ = [bool]($want.J -and ('J' -notin $paused) -and ('J' -notin $stopped))
    $script:runR = [bool]($want.R -and ('R' -notin $paused) -and ('R' -notin $stopped))
    $script:runQ = [bool]($want.Q -and ('Q' -notin $paused) -and ('Q' -notin $stopped))
    $script:runS = [bool]($want.S -and ('S' -notin $paused) -and ('S' -notin $stopped))
    $script:runG = [bool]($want.G -and ('G' -notin $paused) -and ('G' -notin $stopped))
    $script:runD = [bool]($want.D -and ('D' -notin $paused) -and ('D' -notin $stopped))
    $script:runI = [bool]($want.I -and ('I' -notin $paused) -and ('I' -notin $stopped))
}
function Test-TjrAllPaused {
    # 休止で落ちたストリームがあり、回すストリームが 1 本も残っていない
    return [bool](($script:TjrPausedHit.Count -gt 0) -and -not ($runF -or $runT -or $runJ -or $runR -or $runQ -or $runS -or $runG -or $runD -or $runI))
}
function Show-TjrPauseNotice {
    $since = if ($script:TjrPause.Since) { "（$($script:TjrPause.Since)〜）" } else { '' }
    Write-Host "`n[休止] bar-exam の TJR は休止中$since：$(@($script:Paused) -join '・')" -ForegroundColor Yellow
    if ($script:TjrPause.Reason) { Write-Host "  理由: $($script:TjrPause.Reason)" -ForegroundColor Yellow }
    Write-Host "  今回の号令で回すストリームは残っていないので、何もせずに終わります（生成・commit・push なし）。" -ForegroundColor Yellow
    if ($script:TjrPause.Redirect) { Write-Host "  号令の回し先: $($script:TjrPause.Redirect)" -ForegroundColor Cyan }
    Write-Host "  再開＝scripts\tjr-paused.json の pausedStreams から外す ／ 今回だけ回す＝-IgnorePause" -ForegroundColor Yellow
}
Update-TjrRunFlags
if ((Test-TjrAllPaused) -and -not $DryRun) {
    [void](Sync-TjrRepo -ProjectRoot $ProjectRoot)   # pull だけ（commit/push はしない）＝相手 PC の再開を拾う
    Update-TjrRunFlags
}
if (Test-TjrAllPaused) { Show-TjrPauseNotice; exit 0 }

# === スリープ抑止（DryRun 以外・feedback_nbr_keep_awake）===
# TJR は指揮者。各エンジン(tx-v13-runner/jx-batch-runner)も同一プロセス内(& 呼び)で
# keep-awake を立てるが、①最初のエンジン起動前の窓 ②全ストリーム skip 時 を取りこぼす。
# NBR として夜間無人で回す前提上、指揮者自身が冒頭で抑止を立てて全 T→J→R を確実にカバーする
# （ES_CONTINUOUS はスレッド継続＝プロセス終了で自動復帰）。
if (-not $DryRun) {
    try {
        $sig = '[DllImport("kernel32.dll", SetLastError=true)] public static extern uint SetThreadExecutionState(uint esFlags);'
        $PW = Add-Type -MemberDefinition $sig -Name PW -Namespace Win32 -PassThru -ErrorAction Stop
        [void]$PW::SetThreadExecutionState([uint32]2147483651)  # ES_CONTINUOUS|ES_SYSTEM_REQUIRED|ES_DISPLAY_REQUIRED
        Write-Host "[KEEP-AWAKE] スリープ抑止 ON（プロセス終了で自動復帰）" -ForegroundColor DarkGray
    } catch { Write-Host "[KEEP-AWAKE] 抑止設定に失敗（続行）: $($_.Exception.Message)" -ForegroundColor Yellow }
}

# === 科目優先順（ユーザー指示・フォルダ番号順とは別）===
#   ①刑法 ②刑事訴訟法 ③民法 ④民事訴訟法 ⑤商法 ⑥憲法 ⑦行政法
$SubjectOrder = @('刑','刑訴','民','民訴','商','憲','行政')
$SubjectFolder = @{ '刑'='001_刑法'; '刑訴'='002_刑事訴訟法'; '民'='003_民法'; '商'='004_商法'; '民訴'='005_民事訴訟法'; '行政'='006_行政法'; '憲'='007_憲法' }

# === 科目ごとの「仕事あり」判定（ストリーム別自動充当用・粗い存在チェック・番号ピン範囲も考慮）===
function Test-NumInRange { param([int]$n, [int]$From, [int]$To)
    if ($From -gt 0 -and $n -lt $From) { return $false }
    if ($To   -gt 0 -and $n -gt $To)   { return $false }
    return $true
}
function Get-MaxOfficial { param([string]$subj)
    # T/R の境界＝公式の最大既存番号（T=これより先のフロンティア／R=これ以下のさかのぼり）
    $outDir = Join-Path $ProjectRoot "outputs\000_TX\$($SubjectFolder[$subj])"
    $max = 0
    foreach ($f in @(Get-ChildItem $outDir -Filter "${subj}TX*.html" -File -ErrorAction SilentlyContinue)) {
        if ($f.BaseName -match '(\d+)$') { $n = [int]$Matches[1]; if ($n -gt $max) { $max = $n } }
    }
    return $max
}
function Get-TxPending { param([string]$subj, [int]$From = 0, [int]$To = 0)
    $folder = $SubjectFolder[$subj]
    $pdfDir = Join-Path $ProjectRoot "inputs\000_TX\$folder"
    $outDir = Join-Path $ProjectRoot "outputs\000_TX\$folder"
    if (-not (Test-Path $pdfDir)) { return $false }
    $maxOff = Get-MaxOfficial $subj
    foreach ($p in @(Get-ChildItem $pdfDir -Filter '*.pdf' -File -ErrorAction SilentlyContinue)) {
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($p.Name)
        if ($stem -notmatch '^\d+') { continue }
        $n = [int]$Matches[0]
        if ($n -le $maxOff) { continue }   # 過去帯の欠番は R の領分（エンジンと同一規則）
        if (-not (Test-NumInRange $n $From $To)) { continue }
        if (-not (Test-Path (Join-Path $outDir ("${subj}TX{0}.html" -f $n.ToString('000'))))) { return $true }
    }
    return $false
}
function Get-QPending {
    # Q（§v13q 付随・特別枠・過渡）：刑訴TX の既存 _lex で答案圧縮（tx-anscomp-line）未展開の残数。
    # 0 件＝完遂（該当なし SKIP が正常）。対象科目は当面 刑訴 固定（2026-07-28 ユーザー指示の残件 081-179）。
    $dir = Join-Path $ProjectRoot 'outputs\ux\000_TX\002_刑事訴訟法'
    if (-not (Test-Path $dir)) { return 0 }
    $c = 0
    foreach ($lex in @(Get-ChildItem $dir -Filter '*_lex.html' -File -ErrorAction SilentlyContinue)) {
        if (-not (Select-String -LiteralPath $lex.FullName -Pattern 'tx-anscomp-line' -Quiet -ErrorAction SilentlyContinue)) { $c++ }
    }
    return $c
}
function Get-GPending {
    # G（§v14 THE GIST ストーリー型の付随・特別枠・過渡）：今すぐ処理できる件数をランナー自身に数えさせる
    # （-CountOnly＝科目指定と ESCALATE 除外をランナーと同じ式で適用。全科目合算・ESCALATE 込みで数えると、
    # 「TJR処理 商」で仕事が無いのに毎バッチ G を起動し「完遂」と誤表示していた・2026-09-17 レビュー指摘）。
    if (-not (Test-Path $GRunner)) { return 0 }
    $p = @{ CountOnly = $true; ProjectRoot = $ProjectRoot }
    if ($Subject -and $SSubjectMap.ContainsKey($Subject)) { $p.Subject = $SSubjectMap[$Subject] }
    $out = & $GRunner @p 2>$null
    $n = 0
    foreach ($ln in @($out)) { if ("$ln".Trim() -match '^\d+$') { $n = [int]"$ln".Trim() } }
    return $n
}
function Get-DPending {
    # D（§v15 DEDUP・特別枠・過渡）：G と同じくランナー自身に -CountOnly で数えさせる（科目指定・ESCALATE 除外込み）
    if (-not (Test-Path $DRunner)) { return 0 }
    $p = @{ CountOnly = $true; ProjectRoot = $ProjectRoot }
    if ($Subject -and $SSubjectMap.ContainsKey($Subject)) { $p.Subject = $SSubjectMap[$Subject] }
    $out = & $DRunner @p 2>$null
    $n = 0
    foreach ($ln in @($out)) { if ("$ln".Trim() -match '^\d+$') { $n = [int]"$ln".Trim() } }
    return $n
}
function Get-IPending {
    # I（§v16 解く前の🔰導入・特別枠・過渡）：G/D と同じくランナー自身に -CountOnly で数えさせる（科目指定・ESCALATE 除外込み）
    if (-not (Test-Path $IRunner)) { return 0 }
    $p = @{ CountOnly = $true; ProjectRoot = $ProjectRoot }
    if ($Subject -and $SSubjectMap.ContainsKey($Subject)) { $p.Subject = $SSubjectMap[$Subject] }
    $out = & $IRunner @p 2>$null
    $n = 0
    foreach ($ln in @($out)) { if ("$ln".Trim() -match '^\d+$') { $n = [int]"$ln".Trim() } }
    return $n
}
function Get-SPending {
    # S（§v13w「📖 CONTEXT」付随・特別枠・過渡）：正誤表の記述に data-brief-story が
    # 1 つも入っていない _lex の残数を**全科目**で合算する。ランナーは仕事のある科目へ均等に配る
    # （ラウンドロビン・2026-08-31 ユーザー指示）ので、ここは「どこかに仕事があるか」だけを見る。
    # 二重処理は claim ＋リモート執筆済み検知で回避。
    $c = 0
    foreach ($folder in @('001_刑法', '002_刑事訴訟法', '003_民法', '005_民事訴訟法', '004_商法', '007_憲法', '006_行政法')) {
        $dir = Join-Path $ProjectRoot "outputs\ux\000_TX\$folder"
        if (-not (Test-Path $dir)) { continue }
        foreach ($lex in @(Get-ChildItem $dir -Filter '*_lex.html' -File -ErrorAction SilentlyContinue)) {
            if (-not (Select-String -LiteralPath $lex.FullName -Pattern 'statement-verdict-table' -Quiet -ErrorAction SilentlyContinue)) { continue }
            if (-not (Select-String -LiteralPath $lex.FullName -Pattern 'data-brief-story=' -Quiet -ErrorAction SilentlyContinue)) { $c++ }
        }
    }
    return $c
}
function Get-RPending { param([string]$subj, [int]$From = 0, [int]$To = 0)
    $folder = $SubjectFolder[$subj]
    $pdfDir = Join-Path $ProjectRoot "inputs\000_TX\$folder"
    # 公式最大番号以下の欠番補完（PDF あり・公式なし＝過去帯の未生成穴・エンジンと同一規則）。
    # 旧 (a)＝旧版 _lex の作り直しは、TX を公式のみにした 2026-10-18 に廃止（エンジンと同時）。
    if (Test-Path $pdfDir) {
        $outDir = Join-Path $ProjectRoot "outputs\000_TX\$folder"
        $maxOff = Get-MaxOfficial $subj
        foreach ($p in @(Get-ChildItem $pdfDir -Filter '*.pdf' -File -ErrorAction SilentlyContinue)) {
            $stem = [System.IO.Path]::GetFileNameWithoutExtension($p.Name)
            if ($stem -notmatch '^\d+') { continue }
            $n = [int]$Matches[0]
            if ($n -gt $maxOff) { continue }
            if (-not (Test-NumInRange $n $From $To)) { continue }
            if (-not (Test-Path (Join-Path $outDir ("${subj}TX{0}.html" -f $n.ToString('000'))))) { return $true }
        }
    }
    return $false
}
function Get-TxStreamCount { param([string]$subj, [switch]$Regen)
    # T（公式最大番号より先）／R（-Regen＝公式最大番号以下の欠番）の未生成の件数。Get-TxPending／Get-RPending と同じ規則で数える
    # （TX 合計枠の融通用の粗い件数＝相手 PC の予約・ESCALATE は見ない）。
    if ([string]::IsNullOrWhiteSpace($subj)) { return 0 }
    $folder = $SubjectFolder[$subj]
    $pdfDir = Join-Path $ProjectRoot "inputs\000_TX\$folder"
    $outDir = Join-Path $ProjectRoot "outputs\000_TX\$folder"
    if (-not (Test-Path $pdfDir)) { return 0 }
    $maxOff = Get-MaxOfficial $subj
    $c = 0
    foreach ($p in @(Get-ChildItem $pdfDir -Filter '*.pdf' -File -ErrorAction SilentlyContinue)) {
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($p.Name)
        if ($stem -notmatch '^\d+') { continue }
        $n = [int]$Matches[0]
        if ($Regen) { if ($n -gt $maxOff) { continue } } else { if ($n -le $maxOff) { continue } }
        if (-not (Test-Path (Join-Path $outDir ("${subj}TX{0}.html" -f $n.ToString('000'))))) { $c++ }
    }
    return $c
}
function Resolve-SharedQuota { param([int]$MaxA, [int]$MaxB, [int]$AvailA, [int]$AvailB)
    # 2 ストリームの基本単位（MaxA・MaxB）の合計を 1 バッチの枠とし、仕事（Avail）が基本単位に足りない側の余りを相方へ回す。
    # 例：TX 合計 10＝T 7＋R 3。T の残りが 2 問なら T 2／R 8、T が尽きたら R 10、R が尽きたら T 10（2026-12-07）。
    $qa = [Math]::Max(0, [Math]::Min($MaxA, $AvailA)); $qb = [Math]::Max(0, [Math]::Min($MaxB, $AvailB))
    $left = ($MaxA + $MaxB) - $qa - $qb
    # 基本単位 0（-MaxR 0 など＝そのストリームを止める指定）の側へは回さない
    if ($left -gt 0 -and $MaxA -gt 0) { $qadd = [Math]::Max(0, [Math]::Min($left, $AvailA - $qa)); $qa += $qadd; $left -= $qadd }
    if ($left -gt 0 -and $MaxB -gt 0) { $qadd = [Math]::Max(0, [Math]::Min($left, $AvailB - $qb)); $qb += $qadd }
    return @{ A = $qa; B = $qb }
}
function Get-JxPending { param([string]$subj, [int]$From = 0, [int]$To = 0)
    $folder = $SubjectFolder[$subj]
    $base = Join-Path $ProjectRoot "inputs\001_JX\$folder"
    $outDir = Join-Path $ProjectRoot "outputs\001_JX\$folder"
    # 同番号の講義逐語（.txt/.md）が無い PDF は jx-batch-runner が SKIP_NO_TRANSCRIPT で除外するため、
    # ここでも「仕事あり」に数えない（2026-10-07）。数えると逐語欠落の 1 件（例：民JX001）だけで J がその科目へ
    # 張り付き、batch-runner 側で PENDING 0 件のまま他科目へフォールスルーせず毎バッチ空振りする。
    # 番号抽出は batch-runner の Get-TranscriptNumber と同じ規則（'重問(?:逐語)?NN' → 先頭数字）。
    $transNums = @{}
    foreach ($d in @((Join-Path $base '講義逐語'), $base)) {
        if (-not (Test-Path $d)) { continue }
        foreach ($t in @(Get-ChildItem $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.txt', '.md' })) {
            $ts = [System.IO.Path]::GetFileNameWithoutExtension($t.Name)
            if ($ts -match '重問(?:逐語)?\s*0*(\d+)') { $transNums[[int]$Matches[1]] = $true }
            elseif ($ts -match '^0*(\d+)')            { $transNums[[int]$Matches[1]] = $true }
        }
    }
    foreach ($d in @((Join-Path $base '重問PDF'), $base)) {
        if (-not (Test-Path $d)) { continue }
        foreach ($p in @(Get-ChildItem $d -Filter '*.pdf' -File -ErrorAction SilentlyContinue)) {
            $stem = [System.IO.Path]::GetFileNameWithoutExtension($p.Name)
            if ($stem -notmatch '^\d+') { continue }
            $n = [int]$Matches[0]
            if (-not (Test-NumInRange $n $From $To)) { continue }
            if (-not $transNums.ContainsKey($n)) { continue }   # 逐語なし＝batch-runner でも対象外
            if (-not (Test-Path (Join-Path $outDir ("${subj}JX{0}.html" -f $n.ToString('000'))))) { return $true }
        }
    }
    return $false
}

# === ストリーム別の科目確定（2026-07-18 ユーザー指示）===
# 優先順で「そのストリームに仕事のある科目」を独立に選ぶ。-Subject 明示時はその科目を先頭に
# 置き、仕事が無ければ優先順の残りへフォールスルー（例：-Subject 刑訴 で R は刑訴に無ければ刑へ）。
function Resolve-StreamSubject { param([string]$stream, [int]$From = 0, [int]$To = 0)
    $order = if ([string]::IsNullOrWhiteSpace($Subject)) { $SubjectOrder }
             else { @($Subject) + @($SubjectOrder | Where-Object { $_ -ne $Subject }) }
    foreach ($s in $order) {
        $has = $false
        switch ($stream) {
            'T' { $has = Get-TxPending $s $From $To }
            'J' { $has = Get-JxPending $s $From $To }
            'R' { $has = Get-RPending  $s $From $To }
        }
        if ($has) { return $s }
    }
    return ''
}

# === F（修復）ストリーム：tjr-audit.py の検出 → 回収コミット／修復再生成へ振り分け ===
# 台帳（logs\tjr-repair-ledger.json・PCローカル）で同一問題の修復試行を数え、2回失敗で自動再試行を
# 停止（ESCALATE）＝壊れた入力等で無限に claude -p を回してトークンを溶かさない（省エネ規律）。
function Read-RepairLedger {
    if (Test-Path $RepairLedger) {
        try { return (Get-Content $RepairLedger -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable) } catch { return @{} }
    }
    return @{}
}
function Save-RepairLedger { param($Ledger)
    if (-not (Test-Path $LogsDir)) { New-Item -Path $LogsDir -ItemType Directory -Force | Out-Null }
    ($Ledger | ConvertTo-Json -Depth 5) | Out-File -FilePath $RepairLedger -Encoding utf8
}
function Add-RepairReport { param([string[]]$Lines)
    if ($Lines.Count -eq 0) { return }
    if (-not (Test-Path $LogsDir)) { New-Item -Path $LogsDir -ItemType Directory -Force | Out-Null }
    Add-Content -Path $RepairReport -Encoding utf8 -Value (@("## $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') TJR-F") + $Lines + @(''))
}
function Invoke-GitPushWithRetry {
    # 2026-07-27: 安全 push（tjr-claim.ps1）へ委譲。push 拒否 → pull --rebase -X ours（同一
    # ファイル衝突はリモート先着版を採用）→ 再 push。解決不能でも rebase --abort で必ず復帰
    # ＝旧実装の「rebase 途中放置→以降の commit 全滅」を根絶。
    return (Invoke-TjrSafePush -ProjectRoot $ProjectRoot -MaxTries 3 -Label 'TJR-F')
}
function Invoke-FStream {
    # 戻り値: @{ Rc=<0/1>; Dispatched=<今回実際に動かした件数>; Actionable=<監査の要対応件数> }
    $res = @{ Rc = 0; Dispatched = 0; Actionable = 0 }
    if (-not (Test-Path $AuditTool)) {
        Write-Host "[SKIP] F：監査ツール不在: $AuditTool" -ForegroundColor Yellow
        return $res
    }
    Write-Host "`n———————— F（修復＝エラー品・未完成品の検出/回収） 開始 ————————" -ForegroundColor Green
    if (-not (Test-Path $LogsDir)) { New-Item -Path $LogsDir -ItemType Directory -Force | Out-Null }
    $auditJson = Join-Path $LogsDir 'tjr-audit-latest.json'
    Remove-Item -LiteralPath $auditJson -Force -ErrorAction SilentlyContinue
    $auditArgs = @($AuditTool, '--root', $ProjectRoot, '--json', $auditJson, '--min-age-min', '45')
    if (-not $DryRun) { $auditArgs += '--fix-safe' }   # G66/G69 のみの失敗は決定論ツールで無料修復
    & python @auditArgs | Out-Host
    if (-not (Test-Path $auditJson)) {
        Write-Host "[F] 監査 JSON なし（監査ツール失敗）→ F をスキップして続行" -ForegroundColor Yellow
        $res.Rc = 1; return $res
    }
    try { $audit = Get-Content $auditJson -Raw -Encoding utf8 | ConvertFrom-Json }
    catch { Write-Host "[F] 監査 JSON 解析失敗 → F をスキップして続行" -ForegroundColor Yellow; $res.Rc = 1; return $res }
    $res.Actionable = [int]$audit.summary.actionable

    # 台帳の掃除は actionable=0 の早期 return より前に行う（監査に出なくなった項目＝修復完了とみなし削除）。
    # 末尾でだけ掃除すると「修復完了→クリーン」の回で stale な attempts が残り、同じ番号が将来
    # 別の事故で壊れたときに即 ESCALATE する誤動作になる（DryRun は状態を変えないので掃除しない）。
    $ledger = @{}
    if (-not $DryRun) {
        $ledger = Read-RepairLedger
        $activeIds = @(@($audit.txRepairs) + @($audit.jxRepairs) | Where-Object { $_ } | ForEach-Object { $_.id })
        $stale = @($ledger.Keys | Where-Object { $activeIds -notcontains $_ })
        if ($stale.Count -gt 0) {
            foreach ($k in $stale) { $ledger.Remove($k) }
            Save-RepairLedger $ledger
        }
    }

    if ($res.Actionable -eq 0) {
        Write-Host "[F] 修復対象なし（クリーン）" -ForegroundColor Green
        return $res
    }
    if ($DryRun) {
        Write-Host "[F][DRY-RUN] 修復対象 $($res.Actionable) 件（内訳は上記監査出力）。実行はしない。" -ForegroundColor Yellow
        return $res
    }

    $reportLines = @()

    # --- 1) 回収コミット（検証PASSの未コミット残骸＝再生成不要・安価） ---
    $commitItems = @(@($audit.txCommits) + @($audit.jxCommits) | Where-Object { $_ })
    foreach ($c in $commitItems) {
        # 監査 JSON の path は repo 相対・スラッシュ区切り。git は Windows でもスラッシュを解する
        # ため変換せずそのまま `git -C` に渡す（バックスラッシュ変換は Linux pwsh で壊れる）。
        $paths = @($c.paths)
        try {
            & git -C $ProjectRoot add -- @paths 2>&1 | Out-Null
            & git -C $ProjectRoot commit -m "fix(TJR-F): $($c.problemId) の未コミット成果物を回収（検証PASS）" 2>&1 | Out-Null
            Write-Host "[F-COMMIT] $($c.problemId) を回収コミット（$($paths.Count) ファイル）: $($c.note)" -ForegroundColor Green
            $res.Dispatched++
        } catch { Write-Host "[F-COMMIT FAIL] $($c.problemId): $_" -ForegroundColor Yellow; $res.Rc = 1 }
    }
    if ($commitItems.Count -gt 0 -and -not $NoPush) {
        if (Invoke-GitPushWithRetry) { Write-Host "[F-COMMIT] push 済" -ForegroundColor Green }
        else { Write-Host "[F-COMMIT] push 未了（リモート先行。以後のストリームの push か手動回収で反映）" -ForegroundColor Yellow }
    }

    # --- 2) TX 修復再生成（tx-v13-runner -RepairIds・上限 MaxF/バッチ・台帳で再試行制御） ---
    $txQueue = @()
    foreach ($r in @($audit.txRepairs | Where-Object { $_ })) {
        $att = 0; if ($ledger.ContainsKey($r.id)) { $att = [int]$ledger[$r.id].attempts }
        if ($att -ge 2) {
            Write-Host "[F-ESCALATE] $($r.problemId)：修復 $att 回失敗済み → 自動再試行を停止（手動対応要・logs\tjr-repair-report.md）" -ForegroundColor Red
            $reportLines += "- ESCALATE $($r.problemId)（修復 $att 回失敗→自動停止）: $($r.reasons -join '；')"
            $res.Rc = 1
            continue
        }
        $txQueue += $r
    }
    foreach ($grp in @($txQueue | Select-Object -First $MaxF | Group-Object subject)) {
        $ids = @($grp.Group | ForEach-Object { $_.number }) -join ','
        foreach ($r in $grp.Group) {
            if (-not $ledger.ContainsKey($r.id)) { $ledger[$r.id] = @{ attempts = 0 } }
            $ledger[$r.id].attempts = [int]$ledger[$r.id].attempts + 1
            $ledger[$r.id].last = Get-Date -Format 's'
            $ledger[$r.id].reasons = ($r.reasons -join '；')
        }
        Save-RepairLedger $ledger
        Write-Host "[F] TX 修復再生成 → $($grp.Name): $ids" -ForegroundColor Cyan
        $p = @{ Subject = $grp.Name; RepairIds = $ids; MaxProblems = @($grp.Group).Count; ProjectRoot = $ProjectRoot }
        if ($NoPush) { $p.NoPush = $true }
        & $TxRunner @p | Out-Host
        if ($LASTEXITCODE -ne 0) { $res.Rc = 1 }
        $res.Dispatched += @($grp.Group).Count
    }

    # --- 3) JX 修復再生成（jx-batch-runner -RepairNumbers・上限 MaxFJx/バッチ・台帳で再試行制御） ---
    #   J 休止中（scripts\tjr-paused.json）は JX を作り直さない＝検出だけレポートへ残す。
    $jxQueue = @()
    $jxRepairItems = @($audit.jxRepairs | Where-Object { $_ })
    if ('J' -in $Paused -and $jxRepairItems.Count -gt 0) {
        Write-Host "[F] JX 修復 $($jxRepairItems.Count) 件は J 休止中のため見送り（レポートに記録）" -ForegroundColor DarkYellow
        foreach ($r in $jxRepairItems) { $reportLines += "- PAUSED $($r.problemId)（J 休止中のため JX 修復を見送り）: $($r.reasons -join '；')" }
        $jxRepairItems = @()
    }
    foreach ($r in $jxRepairItems) {
        $att = 0; if ($ledger.ContainsKey($r.id)) { $att = [int]$ledger[$r.id].attempts }
        if ($att -ge 2) {
            Write-Host "[F-ESCALATE] $($r.problemId)：修復 $att 回失敗済み → 自動再試行を停止（手動対応要・logs\tjr-repair-report.md）" -ForegroundColor Red
            $reportLines += "- ESCALATE $($r.problemId)（修復 $att 回失敗→自動停止）: $($r.reasons -join '；')"
            $res.Rc = 1
            continue
        }
        $jxQueue += $r
    }
    foreach ($r in @($jxQueue | Select-Object -First $MaxFJx)) {
        if (-not $ledger.ContainsKey($r.id)) { $ledger[$r.id] = @{ attempts = 0 } }
        $ledger[$r.id].attempts = [int]$ledger[$r.id].attempts + 1
        $ledger[$r.id].last = Get-Date -Format 's'
        $ledger[$r.id].reasons = ($r.reasons -join '；')
        Save-RepairLedger $ledger
        Write-Host "[F] JX 修復再生成 → $($r.problemId)" -ForegroundColor Cyan
        $p = @{ Subject = $r.subject; RepairNumbers = "$($r.number)"; MaxProblems = 1; SkipAudio = $true; Finalize = $true; ProjectRoot = $ProjectRoot }
        if ($NoPush) { $p.NoPush = $true }
        & $JxRunner @p | Out-Host
        if ($LASTEXITCODE -ne 0) { $res.Rc = 1 }
        $res.Dispatched++
    }

    # --- 4) report-only・副産物欠落はレポートへ（副産物の修復は ②-verify／rx-arb-autofill の領分） ---
    foreach ($ro in @($audit.reportOnly | Where-Object { $_ })) { $reportLines += "- REPORT $($ro.path): $($ro.reasons -join '；')" }
    # 副産物の休止中（tjr-paused.json の pauseByproducts）は欠落が正常なのでレポートしない（毎バッチの雑音になる）
    if (-not $PauseByproducts) {
        foreach ($g in @($audit.byproductGaps | Where-Object { $_ })) { $reportLines += "- GAP $($g.problemId): 副産物欠落 $($g.missing -join '/')（autofill/②-verify が回収）" }
    }
    Add-RepairReport -Lines $reportLines

    return $res
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  TJR 処理  Batches=$Batches  Subject=$(if($Subject){"$Subject(優先)"}else{'(ストリーム別自動)'})  Only=$(if($Only){$Only}else{'(全部)'})  DryRun=$DryRun" -ForegroundColor Cyan
Write-Host "  ピン: TX=$TxFrom-$TxTo  JX=$JxFrom-$JxTo  R=$RFrom-$RTo   基本単位 F:$MaxF(+JX$MaxFJx) T:$MaxTX J:$MaxJX R:$MaxR（TX 合計 $($MaxTX + $MaxR)）" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

# === ストリーム実行ヘルパ ===
function Invoke-TxStream {
    param([switch]$Regen, [int]$Max, [int]$From, [int]$To, [string]$StreamSubject)
    if (-not (Test-Path $TxRunner)) { Write-Host "[SKIP] TX エンジン不在: $TxRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ Subject = $StreamSubject; ProjectRoot = $ProjectRoot }
    if ($From -gt 0 -or $To -gt 0) {           # ピン：範囲全件
        $p.FromNumber = $From; $p.ToNumber = $To
        $p.MaxProblems = [Math]::Max(1, ($To - $From + 1))
    } else { $p.MaxProblems = $Max }           # 通常：最若番から基本単位
    if ($Regen)  { $p.Regen = $true }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    $label = if ($Regen) { "R（欠番補完・$StreamSubject）" } else { "T（新規TX・$StreamSubject）" }
    Write-Host "`n———————— $label 開始 ————————" -ForegroundColor Green
    # 子ランナーが success ストリームに何か漏らしても（例: 監査 check-duplicates の stdout）、
    # それを関数戻り値に混ぜて $rcT を配列化させないため Out-Host で host へ流し、終了コードだけ返す。
    & $TxRunner @p | Out-Host
    return $LASTEXITCODE
}
function Invoke-JxStream {
    param([int]$Max, [int]$From, [int]$To, [string]$StreamSubject)
    if (-not (Test-Path $JxRunner)) { Write-Host "[SKIP] JX エンジン不在: $JxRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ Subject = $StreamSubject; SkipAudio = $true; ProjectRoot = $ProjectRoot; Finalize = $true }
    if ($From -gt 0 -or $To -gt 0) {
        $p.FromNumber = $From; $p.ToNumber = $To
        $p.MaxProblems = [Math]::Max(1, ($To - $From + 1))
    } else { $p.MaxProblems = $Max }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    $jLabel = if ($PauseByproducts) { '新規JX・副産物は休止中' } else { '新規JX＋副産物' }
    Write-Host "`n———————— J（$jLabel・$StreamSubject） 開始 ————————" -ForegroundColor Green
    # 同上：JX ランナーの success ストリーム漏れで $rcJ を配列化させない。
    & $JxRunner @p | Out-Host
    return $LASTEXITCODE
}

function Invoke-QStream {
    param([int]$Max)
    if (-not (Test-Path $QRunner)) { Write-Host "[SKIP] Q エンジン不在: $QRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ MaxProblems = $Max; ProjectRoot = $ProjectRoot }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    Write-Host "`n———————— Q（§v13q 付随・刑訴 特別枠） 開始 ————————" -ForegroundColor Green
    & $QRunner @p | Out-Host
    return $LASTEXITCODE
}

# TJR の科目キー（刑/民/…）→ S ランナーの科目キー（刑法/民法/…）への写像。
$SSubjectMap = @{ '刑'='刑法'; '刑訴'='刑訴'; '民'='民法'; '民訴'='民訴'; '商'='商法'; '憲'='憲法'; '行政'='行政法' }
function Invoke-SStream {
    param([int]$Max, [string]$Subj = '', [switch]$Rewrite)
    if (-not (Test-Path $SRunner)) { Write-Host "[SKIP] S エンジン不在: $SRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ MaxProblems = $Max; ProjectRoot = $ProjectRoot }
    # 「TJR処理 刑訴」のような科目指定を S にも伝える（2026-08-31）。従来は渡っておらず、
    # いま学習中の科目へ寄せる号令が S だけ効いていなかった。
    if ($Subj -and $SSubjectMap.ContainsKey($Subj)) { $p.Subject = $SSubjectMap[$Subj] }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    if ($Rewrite) { $p.Rewrite = $true }
    $label = if ($Rewrite) { 'S（§v13w CONTEXT・旧型を新型へ改訂）' } else { 'S（§v13w CONTEXT 付随・優先枠→科目へ均等配分）' }
    if ($p.ContainsKey('Subject')) { $label += "・{0}優先" -f $p.Subject }
    Write-Host "`n———————— $label 開始 ————————" -ForegroundColor Green
    & $SRunner @p | Out-Host
    return $LASTEXITCODE
}

function Invoke-GStream {
    param([int]$Max, [string]$Subj = '')
    if (-not (Test-Path $GRunner)) { Write-Host "[SKIP] G エンジン不在: $GRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ MaxProblems = $Max; ProjectRoot = $ProjectRoot }
    # 「TJR処理 刑訴」の科目指定を G にも伝える（S と同じ写像）
    if ($Subj -and $SSubjectMap.ContainsKey($Subj)) { $p.Subject = $SSubjectMap[$Subj] }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    $label = 'G（§v14 THE GIST ストーリー型の付随・科目へ均等配分）'
    if ($p.ContainsKey('Subject')) { $label += "・{0}優先" -f $p.Subject }
    Write-Host "`n———————— $label 開始 ————————" -ForegroundColor Green
    & $GRunner @p | Out-Host
    return $LASTEXITCODE
}

function Invoke-DStream {
    param([int]$Max, [string]$Subj = '')
    if (-not (Test-Path $DRunner)) { Write-Host "[SKIP] D エンジン不在: $DRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ MaxProblems = $Max; ProjectRoot = $ProjectRoot }
    if ($Subj -and $SSubjectMap.ContainsKey($Subj)) { $p.Subject = $SSubjectMap[$Subj] }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    $label = 'D（§v15 DEDUP＝罠枠の比較表化・科目へ均等配分）'
    if ($p.ContainsKey('Subject')) { $label += "・{0}優先" -f $p.Subject }
    Write-Host "`n———————— $label 開始 ————————" -ForegroundColor Green
    & $DRunner @p | Out-Host
    return $LASTEXITCODE
}

function Invoke-IStream {
    param([int]$Max, [string]$Subj = '')
    if (-not (Test-Path $IRunner)) { Write-Host "[SKIP] I エンジン不在: $IRunner" -ForegroundColor Yellow; return 0 }
    $p = @{ MaxProblems = $Max; ProjectRoot = $ProjectRoot }
    if ($Subj -and $SSubjectMap.ContainsKey($Subj)) { $p.Subject = $SSubjectMap[$Subj] }
    if ($NoPush) { $p.NoPush = $true }
    if ($DryRun) { $p.DryRun = $true }
    $label = 'I（§v16 解く前の🔰導入・科目へ均等配分）'
    if ($p.ContainsKey('Subject')) { $label += "・{0}優先" -f $p.Subject }
    Write-Host "`n———————— $label 開始 ————————" -ForegroundColor Green
    & $IRunner @p | Out-Host
    return $LASTEXITCODE
}

# === 入力プリフライト（2026-09-06 新設）===
# 入力 PDF・逐語は .gitignore 対象で git pull では降りてこない（CLAUDE.md §4-5-bis）。
# 未取込の PC では T/J/R が「仕事がない」のと同じ見え方＝静かな 該当なし SKIP になり、
# 原因が入力欠落だと気づけない（実害＝xnrg2 PC で TX の T が全科目ずっと空振り・2026-09-06 特定）。
# よって「そもそも入力が 1 件も無い科目」を起動時に名指しし、取り込みコマンドまで出す。
function Show-InputPreflight {
    $missTx = @(); $missJx = @()
    foreach ($s in $SubjectOrder) {
        $folder = $SubjectFolder[$s]
        $pdfDir = Join-Path $ProjectRoot "inputs\000_TX\$folder"
        $n = 0
        if (Test-Path $pdfDir) {
            $n = @(Get-ChildItem $pdfDir -Filter '*.pdf' -File -ErrorAction SilentlyContinue |
                   Where-Object { [System.IO.Path]::GetFileNameWithoutExtension($_.Name) -match '^\d+$' }).Count
        }
        if ($n -eq 0) { $missTx += $s }

        $jxDir = Join-Path $ProjectRoot "inputs\001_JX\$folder\重問PDF"
        $m = 0
        if (Test-Path $jxDir) { $m = @(Get-ChildItem $jxDir -Filter '*.pdf' -File -ErrorAction SilentlyContinue).Count }
        if ($m -eq 0) { $missJx += $s }
    }
    if ($missTx.Count -gt 0) {
        Write-Host ("`n[入力欠落] TX の 1問1PDF が 0 件の科目: {0}" -f ($missTx -join '・')) -ForegroundColor Magenta
        Write-Host "  → これらの科目は T/R が『該当なし』になりますが、原因は入力未取込です（仕事が尽きたのではありません）。" -ForegroundColor Magenta
        Write-Host "  → 起動時に Drive から自動で補填します（-DryRun・-NoAutoPull を除く）。それでも残るのは Drive が見えない／Drive にも無いとき。" -ForegroundColor Yellow
        Write-Host "    手動: pwsh -NoProfile -File scripts/tx-pull-inputs-from-drive.ps1（Drive に無ければ、持っている PC で tx-push-inputs-to-drive.ps1）" -ForegroundColor Yellow
    }
    if ($missJx.Count -gt 0) {
        Write-Host ("`n[入力欠落] JX の重問PDF が 0 件の科目: {0}" -f ($missJx -join '・')) -ForegroundColor Magenta
        Write-Host "  → 起動時に Drive から自動で補填します（-DryRun・-NoAutoPull を除く）。それでも残るのは Drive が見えない／Drive にも無いとき。手動: pwsh -NoProfile -File scripts/jx-pull-inputs-from-drive.ps1" -ForegroundColor Yellow
    }
}

# === 入力の自動補填（2026-12-08・ユーザー指示「無いものは Drive から補填する仕組みを」）===
# これまではプリフライト（Show-InputPreflight）が「入力が 0 件の科目」を名指しして取り込みコマンドを出すだけで、取り込みは手作業だった。
# 一部だけ欠けている PC（別の PC で後から分割・追加した科目や番号）は名指しもされず、T/R/J が静かに飛ばしていた。
# 起動のたびに、Drive にあってローカルに無い入力だけを取り込む。取り込みスクリプトは元から差分（既存は上書きしない・
# 一方向・ローカルの余剰は消さない）なので、足りている PC では何も起きず何も出さない。
# Drive が見えない PC では何もしない（直後のプリフライトが欠落を名指しする）。非致命。-NoAutoPull・-DryRun では回さない。
function Invoke-InputAutoPull {
    if ($DryRun -or $NoAutoPull) { return }
    foreach ($job in @(
            @{ Tag = 'TX'; Script = 'tx-pull-inputs-from-drive.ps1' },
            @{ Tag = 'JX'; Script = 'jx-pull-inputs-from-drive.ps1' })) {
        try {
            $o = @(& pwsh -NoProfile -File (Join-Path $ProjectRoot "scripts\$($job.Script)") 2>&1 | ForEach-Object { "$_" })
            if ($LASTEXITCODE -ne 0) {
                # Drive が見えない PC は無言で続行（プリフライトに任せる）。それ以外の失敗は 1 行だけ見せる
                if (-not (($o -join "`n") -match '見つかりません')) {
                    $why = @($o | Where-Object { "$_".Trim() }) | Select-Object -First 1
                    Write-Host ("  [入力] {0} の自動補填がエラーで終了（続行）: {1}" -f $job.Tag, $why) -ForegroundColor DarkYellow
                }
                continue
            }
            $hit = @($o | Where-Object { $_ -match 'コピー [1-9]' })
            if ($hit.Count -gt 0) {
                Write-Host ("`n[入力の自動補填] {0}：Drive にあってローカルに無かった入力を取り込みました" -f $job.Tag) -ForegroundColor Cyan
                $hit | ForEach-Object { Write-Host ("  " + $_.Trim()) -ForegroundColor DarkCyan }
            }
        } catch { Write-Host ("  [入力] {0} の自動補填に失敗（続行）: {1}" -f $job.Tag, $_.Exception.Message) -ForegroundColor DarkYellow }
    }
}
Invoke-InputAutoPull
Show-InputPreflight

# === 実行（Only 指定が無ければ F→T→J→R→Q を全部・直列。バッチ間も直列）===
# どのストリームを回すか（$runF・$runT …）は冒頭の Update-TjrRunFlags が -Only／-SkipX と休止（scripts\tjr-paused.json）から決めている。
# ここへ来るのは、回すストリームが 1 本は残っているとき（全部が休止なら冒頭で終わっている）。
if ($Paused.Count -gt 0) {
    $running = @($TjrStreamNames | Where-Object { Get-Variable -Name "run$_" -Scope Script -ValueOnly })
    Write-Host ("`n[休止] {0} は休止中（scripts\tjr-paused.json・-IgnorePause で無視）。今回回すのは {1}。" -f ($Paused -join '・'), $(if ($running.Count) { $running -join '・' } else { 'なし' })) -ForegroundColor DarkYellow
}
$rcAll = 0
$batchCount = $Batches
if ($DryRun -and $Batches -gt 1) {
    Write-Host "[TJR] DryRun は状態が変わらないため 1 バッチ分のみ表示" -ForegroundColor Yellow
    $batchCount = 1
}

for ($b = 1; $b -le $batchCount; $b++) {
    # 毎バッチ先頭でリモート先行分へ追随＋失効 claim を掃除（二台同時実行の衝突対策・2026-07-27）。
    # 追随してから対象検出することで、相手 PC の生成済み番号を「仕事あり」と誤検出しない。
    if (-not $DryRun) {
        [void](Sync-TjrRepo -ProjectRoot $ProjectRoot)
        # pull で休止の指示（scripts\tjr-paused.json）が届いていれば、このバッチから従う
        Update-TjrRunFlags
        if (Test-TjrAllPaused) { Show-TjrPauseNotice; break }
        Clear-TjrStaleClaims -ProjectRoot $ProjectRoot -NoPush:$NoPush
    }

    # 毎バッチ再解決＝科目の仕事が尽きたら次バッチから優先順の次科目へ自動で移る
    $subT = ''; $subJ = ''; $subR = ''
    if ($runT) { $subT = Resolve-StreamSubject 'T' $TxFrom $TxTo }
    if ($runJ) { $subJ = Resolve-StreamSubject 'J' $JxFrom $JxTo }
    if ($runR) { $subR = Resolve-StreamSubject 'R' $RFrom  $RTo  }
    $qPend = 0
    if ($runQ) { $qPend = Get-QPending }
    $sPend = 0
    if ($runS) { $sPend = Get-SPending }
    $gPend = 0
    if ($runG) { $gPend = Get-GPending }
    $dPend = 0
    if ($runD) { $dPend = Get-DPending }
    $iPend = 0
    if ($runI) { $iPend = Get-IPending }
    $hasTJRWork = [bool]($subT -or $subJ -or $subR -or ($qPend -gt 0) -or ($sPend -gt 0) -or ($gPend -gt 0) -or ($dPend -gt 0) -or ($iPend -gt 0))
    if (-not $hasTJRWork -and -not $runF) {
        Write-Host "`n[TJR] バッチ $b：全ストリーム・全科目で処理対象なし。終了。" -ForegroundColor Green
        break
    }
    Write-Host "`n==================== TJR バッチ $b / $batchCount ====================" -ForegroundColor Cyan
    Write-Host ("  科目割当: T={0}  J={1}  R={2}  F={3}  Q={4}  S={5}  G={6}" -f `
        $(if($subT){$subT}else{'該当なし'}), $(if($subJ){$subJ}else{'該当なし'}), $(if($subR){$subR}else{'該当なし'}), `
        $(if($runF){'全科目監査'}else{'OFF'}), $(if($runQ){"刑訴 残$qPend"}else{'OFF'}), `
        $(if($runS){"優先枠→均等配分 残$sPend"}else{'OFF'}), $(if($runG){"均等配分 残$gPend"}else{'OFF'})) -ForegroundColor Cyan

    # F は毎バッチ先頭（放置品の回収を新規生成より優先＋破損公式が T のフロンティア判定を汚す前に直す）。
    # 修復対象ゼロなら監査（数十秒）だけで即抜けるので常設コストはほぼ無い。
    $fRes = @{ Rc = 0; Dispatched = 0; Actionable = 0 }
    if ($runF) { $fRes = Invoke-FStream }
    if (-not $hasTJRWork -and $fRes.Dispatched -eq 0) {
        if ($fRes.Actionable -gt 0) {
            Write-Host "`n[TJR] バッチ $b：T/J/R 対象なし・F は自動修復不能の残件のみ（logs\tjr-repair-report.md 参照）。終了。" -ForegroundColor Yellow
        } else {
            Write-Host "`n[TJR] バッチ $b：全ストリーム・全科目で処理対象なし（修復対象もなし）。終了。" -ForegroundColor Green
        }
        if ($fRes.Rc -ne 0) { $rcAll = 1 }
        break
    }

    $rcT = 0; $rcJ = 0; $rcR = 0
    # TX の合計枠（T＋R）＝$MaxTX＋$MaxR（既定 7＋3＝10・2026-12-07 ユーザー指示「1 バッチ＝TX 10・JX 3」）。
    # 片方の仕事が基本単位に足りない分は相方へ回す。番号ピン・-Only のときは融通しない（各ストリームの基本単位のまま）。
    $quotaT = $MaxTX; $quotaR = $MaxR
    if ($runT -and $runR -and $TxFrom -eq 0 -and $TxTo -eq 0 -and $RFrom -eq 0 -and $RTo -eq 0) {
        $availT = Get-TxStreamCount $subT
        $availR = Get-TxStreamCount $subR -Regen
        $tq = Resolve-SharedQuota -MaxA $MaxTX -MaxB $MaxR -AvailA $availT -AvailB $availR
        $quotaT = $tq.A; $quotaR = $tq.B
        if ($quotaT -ne $MaxTX -or $quotaR -ne $MaxR) {
            Write-Host ("`n[TX] 合計枠 {0} を融通：T {1}（未生成 {2}）／R {3}（欠番 {4}）" -f ($MaxTX + $MaxR), $quotaT, $availT, $quotaR, $availR) -ForegroundColor Cyan
        }
    }
    if ($runT) {
        if ($subT -and $quotaT -gt 0) { $rcT = Invoke-TxStream -Max $quotaT -From $TxFrom -To $TxTo -StreamSubject $subT }
        else { Write-Host "`n[SKIP] T：全科目で新規TX対象なし" -ForegroundColor Yellow }
    }
    if ($runJ) {
        if ($subJ) { $rcJ = Invoke-JxStream -Max $MaxJX -From $JxFrom -To $JxTo -StreamSubject $subJ }
        else { Write-Host "`n[SKIP] J：全科目で新規JX対象なし" -ForegroundColor Yellow }
    }
    if ($runR) {
        if ($subR -and $quotaR -gt 0) { $rcR = Invoke-TxStream -Regen -Max $quotaR -From $RFrom -To $RTo -StreamSubject $subR }
        else { Write-Host "`n[SKIP] R：全科目を遡って欠番なし＝該当なしでOK（過渡ストリーム）" -ForegroundColor Yellow }
    }
    $rcQ = 0
    if ($runQ) {
        if ($qPend -gt 0) { $rcQ = Invoke-QStream -Max $MaxQ }
        else { Write-Host "`n[SKIP] Q：刑訴TX 残なし＝§v13q 特別枠は完遂（過渡ストリーム）" -ForegroundColor Yellow }
    }
    $rcS = 0
    if ($runS) {
        if ($sPend -gt 0) { $rcS = Invoke-SStream -Max $MaxS -Subj $Subject }
        else {
            # 未執筆が尽きたら、旧型（出題構造型・2026-08-27 以前）の書き直しへ自動フォールバック
            # （ユーザー指示 2026-08-28「その他は TJR の付随で処理」。旧型ゼロならランナーが即「該当なし」）
            $rcS = Invoke-SStream -Max $MaxS -Subj $Subject -Rewrite
        }
    }
    $rcG = 0
    if ($runG) {
        if ($gPend -gt 0) {
            $rcG = Invoke-GStream -Max $MaxG -Subj $Subject
            if ($rcG -eq 2) {
                # 基盤障害（claude のログイン切れ・起動失敗）＝以後のバッチでも同じ失敗を繰り返すだけなので止める
                Write-Host "`n[TJR] G が基盤障害（claude 起動失敗）で停止 → 以後のバッチで G を止める（claude にログインし直してから再実行）" -ForegroundColor Red
                $TjrStopped += 'G'; $runG = $false
            }
        }
        else { Write-Host "`n[SKIP] G：今すぐ処理できる旧型 THE GIST の v13 _lex なし（完遂、または科目指定・ESCALATE 済みのみ）" -ForegroundColor Yellow }
    }
    $rcD = 0
    if ($runD) {
        if ($dPend -gt 0) {
            $rcD = Invoke-DStream -Max $MaxD -Subj $Subject
            if ($rcD -eq 2) {
                Write-Host "`n[TJR] D が基盤障害（claude 起動失敗）で停止 → 以後のバッチで D を止める" -ForegroundColor Red
                $TjrStopped += 'D'; $runD = $false
            }
        }
        else { Write-Host "`n[SKIP] D：今すぐ処理できる §v15 未適用の v13 _lex なし（完遂、または科目指定・ESCALATE 済みのみ）" -ForegroundColor Yellow }
    }
    $rcI = 0
    if ($runI) {
        if ($iPend -gt 0) {
            $rcI = Invoke-IStream -Max $MaxI -Subj $Subject
            if ($rcI -eq 2) {
                Write-Host "`n[TJR] I が基盤障害（claude 起動失敗）で停止 → 以後のバッチで I を止める" -ForegroundColor Red
                $TjrStopped += 'I'; $runI = $false
            }
        }
        else { Write-Host "`n[SKIP] I：今すぐ処理できる🔰導入未設置の _lex なし（完遂、または科目指定・ESCALATE 済みのみ）" -ForegroundColor Yellow }
    }

    Write-Host "`n———————— TJR バッチ $b 集計 ————————" -ForegroundColor Cyan
    if ($runF) { Write-Host ("  F（修復）        exit={0}  実行 {1} 件 / 検出 {2} 件" -f $fRes.Rc, $fRes.Dispatched, $fRes.Actionable) }
    if ($runT) { Write-Host ("  T（新規TX・{0}）  exit={1}" -f $(if($subT){$subT}else{'-'}), $rcT) }
    if ($runJ) { Write-Host ("  J（新規JX・{0}）  exit={1}" -f $(if($subJ){$subJ}else{'-'}), $rcJ) }
    if ($runR) { Write-Host ("  R（欠番補完・{0}）  exit={1}" -f $(if($subR){$subR}else{'-'}), $rcR) }
    if ($runQ) { Write-Host ("  Q（§v13q・刑訴） exit={0}  残={1} 件（バッチ開始時点）" -f $rcQ, $qPend) }
    if ($runS) { Write-Host ("  S（§v13w CONTEXT）  exit={0}  残={1} 件（バッチ開始時点）" -f $rcS, $sPend) }
    if ($runG) { Write-Host ("  G（§v14 GIST）   exit={0}  残={1} 件（バッチ開始時点）" -f $rcG, $gPend) }
    if ($runD) { Write-Host ("  D（§v15 DEDUP）  exit={0}  残={1} 件（バッチ開始時点）" -f $rcD, $dPend) }
    if ($runI) { Write-Host ("  I（§v16 導入）   exit={0}  残={1} 件（バッチ開始時点）" -f $rcI, $iPend) }
    if ($rcT -ne 0 -or $rcJ -ne 0 -or $rcR -ne 0 -or $rcQ -ne 0 -or $rcS -ne 0 -or $rcG -ne 0 -or $rcD -ne 0 -or $rcI -ne 0 -or $fRes.Rc -ne 0) { $rcAll = 1 }
}

Write-Host "`n  TJR 終了 exit=$rcAll" -ForegroundColor Cyan
exit $rcAll

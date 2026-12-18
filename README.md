# 研究タイマー

研究時間を積み上げる Mac アプリ．開始・停止で時間を記録し，今日・直近7日・累積・連続日数を出す．メニューバーに累積時間を表示する．一日のまとめを SNS 向けの縦長画像（1080×1920）で書き出せる．

- 記録は `~/Library/Application Support/ResearchTimer/data.json` に保存（ネット不要）．
- macOS 13 以降．
- ビルド：GitHub Actions（`.github/workflows/build.yml`）が `scripts/build.sh` を回し，dmg を成果物として出す．

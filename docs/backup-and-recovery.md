# バックアップと復旧の運用

この文書は通常起動、自動復旧、手動復旧、バックアップ実行時の挙動を説明します。設定値は[設定ガイド](configuration.md)、内部処理は[構成と処理の流れ](architecture.md)を参照してください。

## 起動時復旧

既定の `WALG_RESTORE_ON_START=true` では、`scripts/startup.sh` がPostgreSQLより先にWAL-Gのバックアップ一覧を確認します。

- 一覧取得に成功し、`base_...` のベースバックアップがあれば、`PGDATA` 直下の全内容を削除してから `WALG_RESTORE_BACKUP_NAME` を復元します。既定は `LATEST` です。
- 明示したバックアップ名が一覧に存在しなければ、データを消す前にコンテナ起動を失敗させます。
- 一覧取得に成功したがバックアップがない場合、`PGDATA` を変更せず公式entrypointへ進みます。
- 一覧取得そのものに失敗した場合も、現状では警告を出して公式entrypointへ進みます。空の `PGDATA` なら新しいクラスタが初期化されることがあります。

バックアップが見つかる起動では、永続ボリューム内のデータも置き換わります。この仕様は永続ボリュームの有無で変わりません。既存のDBを維持したいときは `WALG_RESTORE_ON_START=false` にしてください。

自動復旧で `backup-fetch` が失敗すると、先に既存 `PGDATA` を削除しているため、空または部分的に展開された状態が残る可能性があります。必要なデータがある場合、別のボリュームやコピーを確保してから起動してください。

## 定期バックアップ

`WALG_BACKUP_ENABLED=true` の場合、コンテナ起動時にcronが設定されます。`WALG_BACKUP_CRON_SCHEDULE` の時刻に `scripts/backup.sh` が実行されます。

1. `wal-g backup-push "$PGDATA"` でベースバックアップを作成します。
2. `wal-g delete retain "$WALG_BACKUP_RETAIN_COUNT" --confirm` で保持数を超えたバックアップを削除します。

WALアーカイブ送信はベースバックアップとは別に動作します。初回クラスタ初期化時に `scripts/setup.sh` が設定した `archive_command` から `wal-g wal-push` が呼ばれます。`WALG_BACKUP_ENABLED=false` は定期cronを止め、標準の `postgres` コマンドで起動する場合は `archive_mode=off` として新しいWAL送信も停止します。

ログはcronから `/var/log/wal-g-backup.log` に追記されます。

## 手動バックアップ

コンテナ内で次を実行できます。

```sh
docker compose exec postgres /usr/local/bin/backup.sh
```

これはベースバックアップを作成した後、保持数による削除も実行します。環境変数 `WALG_BACKUP_ENABLED=false` でも、スクリプトを直接実行することは禁止されません。

## 手動復旧

`scripts/restore.sh` は、`PGDATA` が空であることを確認してから `backup-fetch` を行います。既存のファイルが1つでもあれば中止し、削除・上書きしません。PostgreSQLを停止し、空の復旧先を使って実行してください。

既存データを保持するには、元ボリュームを残したまま新しい復旧用ボリュームをComposeの `postgres` サービスに割り当てます。

```sh
docker compose stop postgres
# Composeのpostgres-data割り当てを空の復旧用ボリュームへ変更
docker compose run --rm --no-deps \
  --entrypoint /usr/local/bin/restore.sh postgres
```

復元後は `recovery.signal` を含む `PGDATA` をPostgreSQLで起動し、アーカイブWALの再生を完了させます。復旧後に起動時自動復旧を行わない場合は、`WALG_RESTORE_ON_START=false` を設定します。

## 永続ボリュームを使わない環境

ボリュームなしでも、同じコンテナの単純な再起動では通常コンテナの書き込みレイヤーが残ります。コンテナを削除して作り直すとそのデータは失われます。

- 新しいコンテナで `WALG_RESTORE_ON_START=true` なら、リモートバックアップが見つかった場合に再復元します。
- 新しいコンテナで `WALG_RESTORE_ON_START=false` なら空の `PGDATA` から新規クラスタが初期化されます。
- 同じコンテナで復旧が正常完了すると、PostgreSQLは通常 `recovery.signal` を削除します。signalが残った状態で再起動すれば、PostgreSQL自身がリカバリを続ける場合があります。

## 復旧確認

バックアップ一覧が取れることだけでは、データを実際に復旧できることの確認にはなりません。別の空ボリュームへの定期的な復旧演習と、復元後のDB接続・データ確認を運用に含めてください。

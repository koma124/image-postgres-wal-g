# 構成と処理の流れ

このイメージはPostgreSQL公式イメージをベースに、WAL-Gとcronを追加しています。`startup.sh` が復旧・cron設定を行ったあと、公式entrypointにPostgreSQLの起動を引き継ぎます。

## 起動フロー

```mermaid
flowchart TD
    A[コンテナ起動] --> B[startup.sh]
    B --> C{起動時復旧が有効か}
    C -->|はい| D[バックアップ一覧を取得]
    D --> E{バックアップがあるか}
    E -->|はい| F[PGDATAを空にしてbackup-fetch]
    F --> G[recovery.signalを作成]
    E -->|いいえ| H[PGDATAを維持]
    C -->|いいえ| H
    G --> I[cron設定と必要なら起動]
    H --> I
    I --> J[公式entrypointからPostgreSQL起動]
```

バックアップ一覧の取得に失敗した場合も、現状はエラーをログに出して起動を続けます。空の `PGDATA` なら、公式entrypointが新しいクラスタを初期化することがあります。詳しくは[運用ガイド](backup-and-recovery.md#起動時復旧)を参照してください。

## ファイルの役割

| ファイル | 役割 |
| --- | --- |
| `Dockerfile` | PostgreSQLベースイメージ、WAL-G、cronの導入。スクリプトを配置する |
| `scripts/startup.sh` | 起動時復旧の判定、cron設定、公式entrypointへの引き継ぎ |
| `scripts/setup.sh` | 新規クラスタ初期化時にPostgreSQLのアーカイブ設定を追記 |
| `scripts/backup.sh` | `backup-push` とバックアップ世代整理を実行 |
| `scripts/restore.sh` | 空の `PGDATA` へ手動でバックアップを取得 |

`setup.sh` は `/docker-entrypoint-initdb.d/` に配置されます。PostgreSQL公式イメージの仕様により、これは空の `PGDATA` を初期化する時だけ実行されます。起動ごとに動く復旧やcron設定とは役割が異なります。

## `PGDATA`、ベースバックアップ、WAL

`PGDATA` はPostgreSQLクラスタの実データです。WAL-Gの `backup-fetch` はベースバックアップのファイル群をこのディレクトリに展開します。`recovery.signal` だけではDBを復元できません。

`recovery.signal` はPostgreSQLにアーカイブリカバリを始めさせる合図です。PostgreSQLが `postgresql.conf` の `restore_command` を使い、そこから `wal-g wal-fetch` を呼んで必要なWALを取得・再生します。WAL-G自身がsignalファイルを監視して復旧するわけではありません。通常、復旧完了時にPostgreSQLが `recovery.signal` を削除します。

このリポジトリでは、起動時復旧時に既存 `PGDATA` の直下を消してからベースバックアップを展開し、最後に `recovery.signal` を作ります。古いクラスタと復元したクラスタのファイルが混ざらないようにするためです。そのため、バックアップが見つかる起動では既存 `PGDATA` は置き換わります。

復旧目標時刻を指定する `recovery_target_time` などは、このリポジトリでは設定していません。アーカイブされた利用可能なWALを再生します。PostgreSQLのsignal fileと `restore_command` の仕様は[PostgreSQL公式ドキュメント](https://www.postgresql.org/docs/current/runtime-config-wal.html)、WAL-Gのコマンドは[WAL-G PostgreSQLドキュメント](https://wal-g.readthedocs.io/PostgreSQL/)を参照してください。

## コンテナ内のプロセス

このイメージでは、PostgreSQLとcronが同じコンテナで動きます。cronはバックアップ用の補助プロセスとして起動し、最後に `exec` でPostgreSQL公式entrypointをPID 1へ引き継ぎます。

シェルでentrypoint前後のコマンドをつなぐことは、Dockerイメージでよく使われる手法です。小規模な構成ではcronを同居させる選択もあります。一方、プロセス監視や再起動を個別にしたい構成では、スケジューラーを別サービスにする方が扱いやすくなります。現在の方式は1サービスでの運用を簡潔にする代わりに、起動スクリプトが複数の役割を持つ設計です。

シェルはコマンド実行や設定の受け渡しに適します。複雑な状態遷移、再試行、ロールバック、復旧の検証が増えた場合は、復旧処理を専用のジョブやPostgreSQL向けのオーケストレーションツールへ移すことを検討してください。

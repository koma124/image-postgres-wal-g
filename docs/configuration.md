# 設定ガイド

設定は、Dockerイメージのビルド時引数と、コンテナ起動時の環境変数に分かれます。

## ビルド引数

| 引数 | 既定値 | 説明 |
| --- | --- | --- |
| `POSTGRES_VERSION` | `latest` | ベースにする公式PostgreSQLイメージのタグ |
| `WALG_VERSION` | `3.0.9` | ソースからビルドするWAL-Gのタグ |

例:

```sh
docker build \
  --build-arg POSTGRES_VERSION=latest \
  --build-arg WALG_VERSION=3.0.9 \
  -t postgres-wal-g:local .
```

WAL-G は Ubuntu 24.04 LTS のビルド段で、Go 1.27.4 を使って指定タグのソースからビルドします。実行段では PostgreSQL 公式イメージを使います。GPL-3.0-or-laterの対象となる任意のLZO対応は有効にせず、このイメージで使うLZ4などの機能をビルドします。

`latest` は再ビルド時に別のPostgreSQLメジャーバージョンへ移る可能性があります。実運用では検証したタグを指定し、PostgreSQLとWAL-Gの組み合わせを記録してください。Dockerの[ビルドベストプラクティス](https://docs.docker.com/build/building/best-practices/)もベースイメージのバージョン固定を推奨しています。

CIはPostgreSQL公式のサポート一覧から最新の3メジャーを選び、`postgres:<major>` をベースに、`linux/amd64` と `linux/arm64` で Dockerfile チェック、新規クラスタの起動、`wal-g --version` の実行を確認します。S3 を使うバックアップ・復旧は CI の対象外です。

## コンテナ環境変数

| 変数 | 既定値 | 説明 |
| --- | --- | --- |
| `WALG_RESTORE_ON_START` | `true` | `true` なら起動時にリモートバックアップを確認し、見つかった場合に復元する。`false` なら起動時の `backup-fetch` を省略 |
| `WALG_BACKUP_ENABLED` | `true` | `true` なら定期バックアップcronとWALアーカイブを有効にする。`false` ならcronを起動せず、通常の `postgres` コマンドには `archive_mode=off` を渡す |
| `WALG_BACKUP_CRON_SCHEDULE` | `0 5 * * *` | cron形式のベースバックアップ実行時刻 |
| `WALG_BACKUP_RETAIN_COUNT` | `2` | `wal-g delete retain` で保持するバックアップ世代数 |
| `WALG_RESTORE_BACKUP_NAME` | `LATEST` | 起動時または手動復旧時に選ぶベースバックアップ名 |
| `WALG_COMPRESSION_METHOD` | `lz4` | WAL-Gの圧縮方式 |
| `PGDATA` | ベースイメージ依存 | PostgreSQLデータディレクトリ |
| `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD` | libpq既定またはイメージ設定 | WAL-GからPostgreSQLへ接続する場合の接続設定 |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` | 公式イメージの既定値 | PostgreSQL公式entrypointが新規クラスタを初期化するときの設定 |
| `POSTGRES_DATA_PATH` | `/var/lib/postgresql` | `compose.yaml` がデータボリュームをマウントするパス。これはCompose用変数であり、イメージ環境変数ではない |

WAL-Gのストレージ設定もコンテナ環境変数として渡します。S3では一般に `WALG_S3_PREFIX`、`AWS_REGION` と、実行環境に応じたAWS認証情報を指定します。認証情報をDockerfileの `ARG` や `ENV` に埋め込まず、実行環境のsecret機能を利用してください。ローカルComposeでは `.env` を使えますが、実認証情報を含む `.env` はコミットしないでください。

## 起動モード

両フラグは小文字の文字列 `true` / `false` で指定します。

| `WALG_RESTORE_ON_START` | `WALG_BACKUP_ENABLED` | 動作 |
| --- | --- | --- |
| `true` | `true` | 起動時にバックアップがあれば復元。cronバックアップとWALアーカイブも有効 |
| `false` | `true` | 起動時復元を省略。cronバックアップとWALアーカイブは有効 |
| `true` | `false` | 起動時にバックアップがあれば復元。cronバックアップと新規WAL送信は停止 |
| `false` | `false` | 自動復元・cronバックアップ・新規WAL送信を停止。必要な復旧は手動 |

`WALG_BACKUP_ENABLED=false` はcronを止め、標準の `postgres` 起動時にはWAL送信も止めます。ただし、手動で `scripts/backup.sh` を実行することまでは禁止しません。復元に使う `restore_command` は残します。

`WALG_RESTORE_ON_START=false` は新しい `backup-fetch` を行わない設定です。既存 `PGDATA` に `recovery.signal` が残っていれば、PostgreSQLはそのsignalに従ってリカバリを続けます。このフラグはsignalファイルを削除しません。

## Compose例

リポジトリのルートにある `compose.yaml` がローカル起動用の例です。`.env.example` を `.env` にコピーして使います。サンプルではリモートストレージを設定していないため、自動復元とバックアップは無効です。

```sh
cp .env.example .env
docker compose up --build -d
```

S3利用時は `.env` または実行環境のsecret設定に `WALG_S3_PREFIX`、`AWS_REGION` と認証設定を用意し、`WALG_RESTORE_ON_START` と `WALG_BACKUP_ENABLED` を用途に合わせて有効にしてください。

Compose 例では `POSTGRES_VERSION=latest` と `POSTGRES_DATA_PATH=/var/lib/postgresql` を使います。PostgreSQL 17 以前を使う場合は、`.env` で対象の `POSTGRES_VERSION` と `POSTGRES_DATA_PATH=/var/lib/postgresql/data` をセットで指定してください。既存ボリュームを再利用する場合は、利用中のメジャーとマウント先を維持してください。メジャーが変わる場合は先にデータ移行が必要です。

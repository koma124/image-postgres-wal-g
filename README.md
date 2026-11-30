# postgres-wal-g

PostgreSQL公式イメージにWAL-Gを組み込み、S3などのリモートストレージへのベースバックアップとWALアーカイブ、起動時の復旧を行うコンテナイメージです。

## 重要な動作

既定では、コンテナ起動時にWAL-Gのバックアップ一覧を確認します。バックアップが見つかると、既存の `PGDATA` の中身を削除してからバックアップを復元します。永続ボリュームを使う場合も同じ動作です。設定方法と切り替え方は[設定ガイド](docs/configuration.md)を確認してください。

## ビルド

```sh
docker build --build-arg POSTGRES_VERSION=latest -t postgres-wal-g:local .
```

Dockerfile とローカル Compose の `POSTGRES_VERSION` の既定値は `latest` です。本番では検証済みのPostgreSQLタグを指定してください。ビルド引数とランタイム設定は[設定ガイド](docs/configuration.md)に記載しています。

## ローカル起動

```sh
cp .env.example .env
# .env の POSTGRES_PASSWORD を変更してから実行
docker compose up --build -d
```

サンプルは安全のため、自動復元とバックアップを無効にしています。リモートストレージを設定して本番相当の動作にする方法は設定ガイドを参照してください。

既存のデータボリュームを使う場合は、現在の PostgreSQL メジャーバージョンとマウント先を `.env` に指定してください。`latest` への切り替えでメジャーが変わる場合は、先にデータ移行が必要です。

## GHCR の公開イメージ

```sh
docker pull ghcr.io/koma124/image-postgres-wal-g:latest
```

`main` への push で両アーキテクチャの検証が通ると、PostgreSQL 15 から最新メジャーまで、メジャー番号タグ（例 `:15`、`:19`）を GHCR に公開します。`latest` は、その実行で検証した最新メジャーと同じイメージを指します。各タグには `linux/amd64` と `linux/arm64` が含まれ、Docker が実行環境に合うイメージを選びます。

`main` 向けの PR、手動実行、定期実行では公式サポート対象の最新3メジャーでビルドと起動を検証します。GHCR への公開は `main` への push のときだけ行います。

## ドキュメント

| 文書 | 内容 |
| --- | --- |
| [構成と処理の流れ](docs/architecture.md) | 各スクリプトの役割、`PGDATA`、`recovery.signal`、シェルを使う設計の説明 |
| [設定ガイド](docs/configuration.md) | ビルド引数、環境変数、起動モード、Compose例 |
| [バックアップと復旧の運用](docs/backup-and-recovery.md) | 自動・手動バックアップ、復旧手順、失敗時の挙動、永続ボリュームの扱い |
| [貢献ガイド](.github/CONTRIBUTING.md) | 変更時に守る点とビルド手順 |
| [セキュリティポリシー](.github/SECURITY.md) | 脆弱性報告窓口と対象バージョン |
| [第三者ライセンス表示](THIRD_PARTY_NOTICES.md) | PostgreSQL、WAL-G、ベースイメージのライセンス情報 |

このリポジトリで作成したファイルはApache-2.0で提供します（Copyright 2026 koma）。コンテナに含まれる第三者ソフトウェアにはそれぞれのライセンスが適用されます。詳細は [`LICENSE`](LICENSE) と第三者ライセンス表示を確認してください。

## リポジトリ構成

```text
.
├── .github/CONTRIBUTING.md
├── .github/SECURITY.md
├── .github/workflows/ci.yml
├── .dockerignore
├── .env.example
├── .gitignore
├── compose.yaml
├── Dockerfile
├── README.md
├── LICENSE
├── THIRD_PARTY_NOTICES.md
├── scripts/                 # backup, restore, init, startup scripts
└── docs/                    # architecture, config, operations guides
```

# aws-orgs-foundation

## やりたいこと
~~Mermaidで書いた構成図をそのままTFに変換してデプロイしたい。設計資料がリソースになるようにしたい。~~  
-> 普通に`terraform graph`でよかった。もしくは可視化ツールを使う。

## 本リポジトリで扱う範囲
- AWS Organizations
  - Organization
  - OU
  - SCP

## 外部モジュール
### Organization, OU
https://registry.terraform.io/modules/boldlink/organizations/aws/latest
### SCP
https://registry.terraform.io/modules/boldlink/scp/aws/latest

## 使用方法
1. 状態ファイル格納用S3バケットの用意
2. AWSでOIDC、ロール、ポリシーを設定
3. 環境変数の設定  
`TF_ASSUME_ROLE_ARN`: リソース操作用にAssumeするロールのARN  
`AWS_REGION`: 認証時のリージョン  
`TF_BACKEND_BUCKET`: 状態ファイルを格納するS3バケット名  
4. `config.yaml`、`policies`配下の各ポリシーのJSONファイルを更新
5. Github Actionsを実行

## OUの構成について
<img width="4391" height="2375" alt="ous" src="https://github.com/user-attachments/assets/96750450-dd5c-4dac-8137-fd4214092c15" />

参考: https://dev.classmethod.jp/articles/aws-organizations-best-practice/

## 残タスク
- それぞれのOUにあるべきSCPをしっかり考えたい
- モジュール側が対応しているパラメータにYAML読み込み側も対応
- Organization自体が無かった場合の作成

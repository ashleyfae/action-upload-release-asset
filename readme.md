# Upload Release Asset

A GitHub Action that uploads a file to a GitHub release. This action is designed to be used with the `release` event to automatically attach assets when a release is published.

## Usage

This action should be used in workflows triggered by the `release` event. The action automatically uses the `GITHUB_TOKEN` provided by GitHub Actions.

### Basic Example

```yaml
name: Upload Release Asset
on:
  release:
    types: [published]

jobs:
  upload:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build artifact
        run: |
          # Your build commands here
          zip -r my-app.zip dist/

      - name: Upload Release Asset
        uses: your-username/action-upload-release-asset@v1
        with:
          file: ./my-app.zip
```

### With Custom Content Type

```yaml
- name: Upload Release Asset
  uses: your-username/action-upload-release-asset@v1
  with:
    file: ./my-app.tar.gz
    file-type: application/gzip
```

### Using Outputs

```yaml
- name: Upload Release Asset
  id: upload
  uses: your-username/action-upload-release-asset@v1
  with:
    file: ./my-app.zip

- name: Use asset URLs
  run: |
    echo "API URL: ${{ steps.upload.outputs.asset-url }}"
    echo "Download URL: ${{ steps.upload.outputs.browser-download-url }}"
    echo "Asset ID: ${{ steps.upload.outputs.asset-id }}"
```

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `file` | Yes | - | Path to the file to upload |
| `file-type` | No | `application/zip` | Content type header for the uploaded file |

## Outputs

| Output | Description |
|--------|-------------|
| `asset-url` | API URL to the newly created asset |
| `asset-id` | ID of the newly created asset |
| `browser-download-url` | Browser download URL for the asset |

## Requirements

- This action must be used in a workflow triggered by the `release` event
- The file specified in the `file` input must exist
- The action automatically uses `github.token` for authentication

## Credit

Props to [JasonEtco/upload-to-release](https://github.com/JasonEtco/upload-to-release) for the bulk of the work. Just adjusted it to suit my needs.

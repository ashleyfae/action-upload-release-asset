#!/bin/bash

set -e
set -o pipefail

# Ensure that the GITHUB_TOKEN secret is included
if [[ -z "$GITHUB_TOKEN" ]]; then
  echo "Set the GITHUB_TOKEN env variable."
  exit 1
fi

# Ensure that the file path is present.
if [[ -z "$FILE" ]]; then
  echo "You must include the path to the file to upload."
  exit 1
fi

# Ensure the file exists
if [[ ! -f "$FILE" ]]; then
  echo "File not found: $FILE"
  exit 1
fi

# Prepare the headers
AUTH_HEADER="Authorization: token ${GITHUB_TOKEN}"
CONTENT_LENGTH_HEADER="Content-Length: $(stat -c%s "${FILE}")"
CONTENT_TYPE_HEADER="Content-Type: ${FILE_TYPE}"

# Build the Upload URL from the various pieces
RELEASE_ID=$(jq --raw-output '.release.id // empty' "$GITHUB_EVENT_PATH")
if [[ -z "${RELEASE_ID}" ]] || [[ "${RELEASE_ID}" == "null" ]]; then
  if [[ -z "${RELEASE_TAG}" ]]; then
    echo "There was no release ID in the GitHub event and no release-tag input was provided."
    exit 1
  fi
  echo "No release ID in event payload; looking up release by tag '${RELEASE_TAG}'."
  tag_response=$(curl -sSL -H "${AUTH_HEADER}" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY}/releases/tags/${RELEASE_TAG}")
  RELEASE_ID=$(echo "${tag_response}" | jq --raw-output '.id // empty')
  if [[ -z "${RELEASE_ID}" ]] || [[ "${RELEASE_ID}" == "null" ]]; then
    echo "Could not find a release for tag '${RELEASE_TAG}'."
    echo "API response: ${tag_response}"
    exit 1
  fi
  echo "Found release ID ${RELEASE_ID} for tag '${RELEASE_TAG}'."
fi

FILENAME=$(basename "$FILE")
ENCODED_FILENAME=$(jq -rn --arg name "$FILENAME" '$name|@uri')

# Check if an asset with this name already exists on the release
echo "Checking for existing asset with name: ${FILENAME}"
ASSETS_URL="https://api.github.com/repos/${GITHUB_REPOSITORY}/releases/${RELEASE_ID}/assets"
existing_assets=$(curl -sSL -H "${AUTH_HEADER}" "${ASSETS_URL}")

EXISTING_ASSET=$(echo "${existing_assets}" | jq --raw-output --arg name "$FILENAME" '.[] | select(.name == $name)')

if [[ -n "$EXISTING_ASSET" ]]; then
  echo "Asset '${FILENAME}' already exists on this release. Skipping upload."
  ASSET_URL=$(echo "${EXISTING_ASSET}" | jq --raw-output '.url')
  ASSET_ID=$(echo "${EXISTING_ASSET}" | jq --raw-output '.id')
  BROWSER_DOWNLOAD_URL=$(echo "${EXISTING_ASSET}" | jq --raw-output '.browser_download_url')
  echo "Using existing asset URL ${ASSET_URL}"
  echo "asset-url=${ASSET_URL}" >> "$GITHUB_OUTPUT"
  echo "asset-id=${ASSET_ID}" >> "$GITHUB_OUTPUT"
  echo "browser-download-url=${BROWSER_DOWNLOAD_URL}" >> "$GITHUB_OUTPUT"
  exit 0
fi

# Upload the file
UPLOAD_URL="https://uploads.github.com/repos/${GITHUB_REPOSITORY}/releases/${RELEASE_ID}/assets?name=${ENCODED_FILENAME}"
echo "Uploading to: $UPLOAD_URL"

response=$(curl -sSL -w "\n%{http_code}" \
  -XPOST \
  -H "${AUTH_HEADER}" \
  -H "${CONTENT_LENGTH_HEADER}" \
  -H "${CONTENT_TYPE_HEADER}" \
  --upload-file "${FILE}" \
  "${UPLOAD_URL}")

http_status=$(echo "${response}" | tail -n1)
response_body=$(echo "${response}" | sed '$d')

echo "Upload response (HTTP ${http_status}):"
echo "${response_body}"

if [[ "$http_status" -lt 200 ]] || [[ "$http_status" -ge 300 ]]; then
  echo "Error: Upload failed with HTTP status ${http_status}"
  echo "Response: ${response_body}"
  exit 1
fi

ASSET_URL=$(echo "${response_body}" | jq --raw-output '.url')
ASSET_ID=$(echo "${response_body}" | jq --raw-output '.id')
BROWSER_DOWNLOAD_URL=$(echo "${response_body}" | jq --raw-output '.browser_download_url')

if [[ -z "$ASSET_URL" ]] || [[ "$ASSET_URL" == "null" ]]; then
  echo "No asset URL in response."
  exit 1
else
  echo "Successfully uploaded asset ${ASSET_URL}"
  echo "Browser download URL: ${BROWSER_DOWNLOAD_URL}"
  echo "asset-url=${ASSET_URL}" >> "$GITHUB_OUTPUT"
  echo "asset-id=${ASSET_ID}" >> "$GITHUB_OUTPUT"
  echo "browser-download-url=${BROWSER_DOWNLOAD_URL}" >> "$GITHUB_OUTPUT"
fi

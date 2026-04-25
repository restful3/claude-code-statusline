# claude-code-statusline

Claude Code(CLI)용 statusLine 스크립트. 화면 하단에 모델/브랜치/컨텍스트/요금제 사용량과 리셋까지 남은 시간을 색상과 함께 표시합니다.

## 미리보기

```
Opus 4.7 (1M context) | main | ctx 6% | 5h 31% (3h14m) | 7d 24% (5d5h)
```

- 모델명: 마젠타
- 브랜치: 시안
- 라벨(`ctx`/`5h`/`7d`): dim
- 퍼센트: `<50%` 녹색, `50–79%` 노랑, `≥80%` 빨강
- 남은시간 `(...)`: dim
- 구분자 `|`: 회색

## 표시 항목

| 항목 | 의미 |
|---|---|
| 모델명 | `model.display_name` |
| 브랜치 | 현재 디렉토리의 git 브랜치 |
| `ctx N%` | 현재 세션 컨텍스트 사용률 |
| `5h N% (남은시간)` | 5시간 요금제 사용률 + 리셋까지 남은 시간 |
| `7d N% (남은시간)` | 7일 요금제 사용률 + 리셋까지 남은 시간 |

데이터가 없는 항목은 자동 생략됩니다(예: 첫 메시지 전엔 `5h`/`7d` 미표시).

## 의존성

- `bash`
- `jq` (JSON 파싱)
- `git`
- `date` (Linux의 GNU `date` 권장; macOS BSD `date`도 Unix timestamp 분기는 정상 동작)

설치:

```bash
# Debian / Ubuntu
sudo apt install jq

# macOS
brew install jq
```

## 설치

```bash
# 1) 스크립트 배치
mkdir -p ~/.claude
curl -fsSL https://raw.githubusercontent.com/restful3/claude-code-statusline/main/statusline.sh \
  -o ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh

# 2) Claude Code 재시작
```

그리고 `~/.claude/settings.json`에 다음 블록을 추가하세요(이미 다른 키가 있다면 같은 레벨로 병합):

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh",
    "refreshInterval": 5
  }
}
```

## 동작 확인

statusLine은 갱신될 때마다 입력 JSON을 `/tmp/cc-statusline-input.json`에 덤프하므로, 한 번 갱신된 뒤 다음 명령으로 즉시 출력을 확인할 수 있습니다.

```bash
cat /tmp/cc-statusline-input.json | bash ~/.claude/statusline.sh
```

## 입력 스키마(참고)

이 스크립트가 사용하는 Claude Code statusLine 입력 필드:

- `cwd` 또는 `workspace.current_dir`
- `model.display_name` (없으면 `model.id`)
- `context_window.used_percentage`
- `rate_limits.five_hour.used_percentage`, `rate_limits.five_hour.resets_at`
- `rate_limits.seven_day.used_percentage`, `rate_limits.seven_day.resets_at`

`resets_at`은 Unix epoch 정수와 ISO8601 문자열 양쪽을 처리합니다.

## 라이선스

MIT

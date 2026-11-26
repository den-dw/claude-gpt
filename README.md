# Claude Code через LiteLLM и ChatGPT

Экспериментальная локальная связка: Claude Code → LiteLLM → модель ChatGPT. LiteLLM преобразует запросы Anthropic API и использует OAuth-токен аккаунта ChatGPT; отдельный ключ OpenAI API здесь не настроен. Доступность моделей и совместимость с Claude Code зависят от версии LiteLLM и аккаунта.

## Требования

- Docker с Compose и работающий Docker Engine; на Windows — Docker Desktop с интеграцией WSL 2.
- Bash и OpenSSL на macOS, Linux или в WSL 2.
- Установленный Claude Code в той среде, где запускается клиент.
- Аккаунт ChatGPT с доступом к моделям, указанным в `config/config.yaml`.

Команды ниже выполняются из корня проекта на macOS, Linux или в WSL. Для Windows рекомендуется хранить проект в файловой системе WSL, чтобы права доступа к токенам работали корректно.

## Подготовка и запуск прокси

1. Создайте локальный ключ прокси, если файла ещё нет. Не заменяйте существующий ключ без необходимости: он уже может использоваться в других настройках.

   ```bash
   mkdir -p secrets
   chmod 700 secrets
   if [ ! -e secrets/proxy.env ]; then
     key=$(openssl rand -hex 32) && (umask 077; printf 'LITELLM_MASTER_KEY=sk-%s\n' "$key" > secrets/proxy.env)
     unset key
   else
     printf '%s\n' 'secrets/proxy.env уже существует; оставлен без изменений.'
   fi
   ```

2. Пройдите авторизацию ChatGPT в интерактивном терминале. Следуйте инструкциям команды:

   ```bash
   bash scripts/login-chatgpt.sh
   ```

   Токен сохраняется в `secrets/chatgpt/auth.json`. Не используйте `scripts/init-secrets.sh` для создания ключа: сейчас он выполняет ту же OAuth-авторизацию, что и `login-chatgpt.sh`.

3. Соберите и запустите прокси:

   ```bash
   docker compose up -d --build
   docker compose logs -f litellm
   ```

   Для выхода из просмотра логов нажмите `Ctrl+C`. Прокси доступен только на `127.0.0.1:4000`. После изменения `config/config.yaml` перезапустите его командой `docker compose restart litellm`; после изменения Dockerfile или патча пересоберите образ.

4. Запустите клиент из каталога проекта:

   ```bash
   bash scripts/run-claude-code.sh
   # или продолжить существующую сессию
   bash scripts/run-claude-code.sh --resume
   ```

   Аргументы передаются Claude Code без изменений. Остановка прокси: `docker compose down`.

## Команда из любого каталога

### macOS, Linux и WSL: Bash или Zsh

Добавьте функцию в `~/.bashrc` или `~/.zshrc`, заменив путь на фактическое расположение проекта:

```bash
claude-gpt() {
  bash "$HOME/myprojects/litellm-claude-code/scripts/run-claude-code.sh" "$@"
}
```

Откройте новый терминал или перечитайте соответствующий файл (`source ~/.bashrc` либо `source ~/.zshrc`). Затем запускайте `claude-gpt` или `claude-gpt --resume`. Функция запускает отдельный процесс и не оставляет ключ и настройки прокси в текущей оболочке.

### Windows: PowerShell

Запустите прокси в WSL по инструкции выше. Для нативного Claude Code в PowerShell используйте файл проекта, доступный Windows, например через путь `\\wsl.localhost\<дистрибутив>\home\<пользователь>\litellm-claude-code`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "\\wsl.localhost\<дистрибутив>\home\<пользователь>\litellm-claude-code\scripts\run-claude-code.ps1" --resume
```

Замените путь на свой; для PowerShell 7 вместо `powershell` можно использовать `pwsh`. Скрипт читает `LITELLM_MASTER_KEY` из общего `secrets/proxy.env` и передаёт остальные аргументы Claude Code. Если PowerShell не видит прокси WSL на `127.0.0.1:4000`, используйте Claude Code внутри WSL и Bash-вариант выше; не публикуйте порт в локальную сеть ради обхода проблемы.

## Модели и ограничения

Имена `claude-sonnet-4-5`, `claude-opus-4-5` и `claude-haiku-4-5` — маршруты прокси, а не фактически используемые модели Anthropic. Их соответствия моделям ChatGPT задаются в `config/config.yaml`; Sonnet и Opus сейчас направлены на одну модель. Доступ к конкретным именам зависит от аккаунта и версии LiteLLM.

При продолжении сессии, созданной с Anthropic, история и инструкции передаются другому поставщику. Экспериментальный перевод формата может не поддерживать все блоки, инструменты и функции Claude Code; при ошибке проверьте также новую сессию без `--resume` и логи прокси. Сообщение `No connected db` само по себе не доказывает причину: для диагностики нужны контекст ошибки и логи без секретов.

Dockerfile использует образ LiteLLM с тегом `latest` и применяет локальный патч. Новая версия образа может изменить поведение или сломать сборку; для воспроизводимости закрепите совместимую версию после проверки.

## Безопасность

`secrets/`, включая ключ прокси и OAuth-токены, исключён через `.gitignore`. Это не удаляет уже отслеживаемые файлы из Git. Не отправляйте секреты, логи с токенами и содержимое сессий в публичные репозитории. Доступ к локальному прокси с мастер-ключом даёт доступ к аккаунту ChatGPT; не открывайте его в сеть.

Проверка Bash-запускателя без обращения к API: `bash scripts/test-run-claude-code.sh`.

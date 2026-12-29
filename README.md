# Vence Quando? 📅

**Controle pessoal e familiar de vencimentos — 100% offline**

App Flutter para gerenciar contas, boletos, assinaturas e lembretes de pagamento. Funciona totalmente offline, sem precisar de cadastro ou internet.

## ✨ Funcionalidades

- **Lembretes de vencimento** — Crie alertas para contas recorrentes ou únicas
- **Categorias personalizadas** — Organize por tipo: moradia, transporte, lazer, etc.
- **Compartilhamento familiar** — Sincronize lembretes com membros da família
- **Histórico completo** — Veja pagamentos passados e futuros
- **Notificações locais** — Alertas no dispositivo sem depender de servidor
- **Backup/Restore** — Exporte e importe seus dados (JSON)
- **Tema claro/escuro** — Adapta-se ao sistema ou preferência do usuário
- **100% offline** — Seus dados ficam só no seu aparelho

## 🛠 Tech Stack

- **Flutter** 3.x + Dart 3
- **Riverpod** — Gerenciamento de estado
- **Drift (SQLite)** — Banco de dados local
- **go_router** — Navegação
- **flutter_local_notifications** — Notificações agendadas
- **shared_preferences** — Preferências do usuário

## 📱 Capturas de tela

<!-- Adicione screenshots aqui -->
| Dashboard | Lembretes | Configurações |
|-----------|-----------|---------------|
| ![Dashboard](screenshots/dashboard.png) | ![Reminders](screenshots/reminders.png) | ![Settings](screenshots/settings.png) |

## 🚀 Como rodar

```bash
# Pré-requisitos: Flutter 3.x instalado
flutter pub get
flutter run
```

## 📦 Build

```bash
# Android APK
flutter build apk --release

# iOS (precisa de macOS + Xcode)
flutter build ios --release
```

## 📄 Licença

MIT License — sinta-se livre para usar, modificar e distribuir.

---

**Desenvolvido com ❤️ para quem quer organizar as contas sem complicação.**
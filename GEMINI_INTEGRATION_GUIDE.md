# SB-29: Gemini Integration Implementation Guide

## 🎯 What's Been Implemented

Your hybrid chatbot system is now fully functional with:

- ✅ FAQ database integration via `match_faq` RPC
- ✅ Gemini 1.5 Flash fallback via Edge Function
- ✅ Interactive chat UI with real-time messaging
- ✅ Source identification (📚 FAQ vs ✨ Gemini AI)
- ✅ Riverpod state management
- ✅ Navigation from home page to chatbot

---

## 🏗️ Architecture Overview

### Data Flow

```
User Input
    ↓
ChatbotPage (UI) ← ChatMessagesNotifier (Riverpod State)
    ↓
ChatbotService (Business Logic)
    ├─ Step 1: RPC('match_faq') - Check FAQ database
    │   └─ If confidence ≥ 0.7 → Return FAQ answer
    │
    └─ Step 2: Edge Function('gemini-chat') - Fallback to AI
        └─ Return Gemini response
    ↓
Display with source label + save to DB (TODO SB-30)
```

### File Structure

```
lib/
├── models/
│   └── chat_message_model.dart ........... ChatMessage + MessageSource enum
├── service/
│   └── chatbot_service.dart ............. Core hybrid logic (FAQ + Gemini)
├── providers/
│   └── chatbot_provider.dart ............ Riverpod state management
├── features/chatbot/
│   └── presentation/pages/
│       └── chatbot_page.dart ............ Interactive chat UI
├── routes/
│   └── app_router.dart ................. Added /chatbot route
└── main.dart ........................... Added ProviderScope wrapper
```

---

## 🚀 Quick Start

### 1. Run the App

```bash
cd /home/pon/project-flutter/SiPekaTBC
flutter pub get
flutter run
```

### 2. Navigate to Chat

- Home Page → Click "Mulai Chat" button → Chatbot Page opens

### 3. Send Your First Message

- Type a question about TBC (e.g., "Apa saja gejala awal TBC?")
- Click send button
- Watch the magic happen:
    - If FAQ has an answer → Shows with 📚 label
    - If not → Falls back to Gemini with ✨ label

---

## 📝 Key Configuration

**FAQ Confidence Threshold**: 0.7 (70%)

- If FAQ match score < 70%, triggers Gemini fallback

**Supabase Setup**:

- ✅ RPC Function: `match_faq` (already exists)
- ✅ Edge Function: `gemini-chat` (backend is ready)
- ✅ API Keys: Secured in Supabase Secrets

---

## 🎨 UI Components

### Chat Bubbles

- **User Message**: Gray bubble on right
- **Bot Message**: Green bubble on left
- **Loading**: "Dr. Peka sedang berpikir..." with spinner

### Source Labels

- 📚 **FAQ**: Direct database match
- ✨ **Gemini AI**: AI-powered response
- No label: System messages

### Date Grouping

- "Hari ini" (Today)
- "Kemarin" (Yesterday)
- "d MMM yyyy" format (other dates)

---

## 🔧 How to Extend

### Add Custom Logic

Edit `/lib/service/chatbot_service.dart`:

```dart
// Modify threshold
const double faqConfidenceThreshold = 0.8; // was 0.7

// Add preprocessing
String preprocessQuery(String query) {
  // Your logic here
  return query;
}
```

### Customize UI

Edit `/lib/features/chatbot/presentation/pages/chatbot_page.dart`:

- Modify colors: Change `AppColors.*`
- Modify bubbles: Update `_buildBotMessage()`, `_buildUserMessage()`
- Add features: Typing indicators, emoji reactions, etc.

### Add More Sources

Edit `/lib/models/chat_message_model.dart`:

```dart
enum MessageSource { user, faq, geminiAi, yourNewSource }
```

---

## 🐛 Debug/Troubleshooting

### Check Logs

The service logs all activities:

```
[CHATBOT] Processing message: ...
[CHATBOT] Checking FAQ...
[FAQ] Error calling match_faq: ...
[GEMINI] Invoking gemini-chat edge function...
[DB] Saving chat to database...
```

### Common Issues

**"Maaf, Dr. Peka sedang tidak tersedia"**

- Edge Function might be down
- Check Supabase dashboard
- Verify API key in secrets

**Empty FAQ Response**

- Query might not match any FAQ
- Check FAQ database contents
- Verify RPC function syntax

**UI Not Updating**

- Ensure ProviderScope wraps MaterialApp
- Check Riverpod package version (should be ^3.3.1)

---

## 📚 Related Tickets

- **SB-27**: Display Gemini answers in chat bubbles (✅ DONE)
- **SB-30**: Save chat messages to database (🔜 TODO)
- **SB-28**: FAQ database setup (✅ Done previously)

---

## 🎓 Learn More

- Riverpod Docs: https://riverpod.dev
- Supabase Edge Functions: https://supabase.com/docs/guides/functions
- Flutter Chat UI Patterns: https://github.com/flutter/flutter/issues

---

## 👨‍💻 Code Quality Notes

All files follow:

- ✅ Dart style guidelines
- ✅ Provider pattern (Riverpod)
- ✅ Clean architecture
- ✅ TODO comments for future work
- ⚠️ Print statements for debugging (remove before production)

---

**Ready to chat?** 🚀 Click "Mulai Chat" from the home page!

# MindBloom

![MindBloom’s Flutter mood check-in app connects to an Express API backed by MongoDB and a Flask service for text classification.](docs/images/mindbloom-overview.png)

<img width="2880" height="2880" alt="20261202_092001" src="https://github.com/user-attachments/assets/cd514101-0c02-4825-a071-b4fef24f4bb3" />
<img width="2880" height="2880" alt="20261202_092040" src="https://github.com/user-attachments/assets/00397a20-7ddc-4985-b588-3dab7631b453" />


MindBloom is a mental health self-assessment app. Users can complete PHQ-9 and GAD-7 questionnaires, describe how they feel in a free-text check-in, follow a seven-day plan of breathing, meditation, and journaling activities, and review their progress over time.

## How the project fits together

| Component | Entry point | Responsibilities |
| --- | --- | --- |
| Flutter client | [client/lib/main.dart](client/lib/main.dart) | Presents assessments, check-ins, plans, progress charts, chat, and reward screens. Its shared HTTP client reads the API address from `client/.env` and attaches the signed-in user's token. |
| Express backend | [server/server.js](server/server.js) | Authenticates users, scores questionnaires, manages plans and check-in history, and stores records in MongoDB through Mongoose. It also provides rule-based chat and an optional Gemini behavioral-analysis endpoint. |
| Flask ML service | [ml/app.py](ml/app.py) | Loads the bundled scikit-learn text classifier and vectorizer, analyzes English text, and returns a prediction alongside keyword-based results. |

The Flutter client sends assessment requests to Express. For **PHQ-9, GAD-7, and quick checks**, Express calculates the score and saves the assessment in MongoDB. For a **free-text AI check-in**, Flutter combines the user's answers and sends them to `POST /api/assessment/ml-analyze`. Express forwards the text to Flask at `http://localhost:5001/ml/analyze` and returns the result to Flutter.

## Run locally

Use a separate terminal for each component. Start each numbered step from the repository root. The examples use a Bash-compatible shell.

### 1. Start the ML service

Use Python 3 with `venv` and pip. Both bundled model files record scikit-learn version `1.9.0`, so the install command selects that version. On first startup, Flask's entry point asks NLTK to download the English stopwords and Punkt resources.

```bash
cd ml
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt "scikit-learn==1.9.0"
python app.py
```

Keep Flask running on port `5001` on the same host as Express. The repository includes the trained model, so training is optional.

### 2. Start the backend

Use Node.js 20.19.0 or later, npm, and a running MongoDB instance. Create `server/.env` with the following settings. Set `JWT_SECRET` to a private random value and use your MongoDB connection string if the database runs elsewhere.

```dotenv
MONGO_URI=mongodb://127.0.0.1:27017/mindbloom
JWT_SECRET=replace-with-a-private-random-value
PORT=5000
```

For `POST /api/behavior/analyze`, also set `GEMINI_API_KEY` in `server/.env`. That endpoint sends the user's latest saved questionnaire and check-ins from the past seven days to Gemini. The local text classifier runs independently of Gemini.

```bash
cd server
npm ci
npm run dev
```

The server logs the MongoDB connection when it succeeds. Use `npm start` to run the same API without the development file watcher.

### 3. Start the Flutter client

The project pins Flutter `3.22.2` in [client/.fvmrc](client/.fvmrc). Create `client/.env` before starting Flutter. For a browser on the development machine, use the following value.

```dotenv
API_BASE_URL=http://127.0.0.1:5000/api
```

For the standard Android emulator, use `http://10.0.2.2:5000/api`. For a physical device on the same network, replace the host with the development machine's LAN IP. For a local HTTP Android build, also add that LAN address to `client/android/app/src/main/res/xml/network_security_config.xml` and rebuild the APK. Keep the phone and computer on the same trusted Wi-Fi network and leave the local services running. Keep the `/api` suffix and match the backend port. Flutter bundles this file as an asset, so keep server credentials in `server/.env`.

```bash
cd client
flutter pub get
flutter run -d chrome
```

For a device build, run `flutter devices` and pass its device ID to `flutter run -d`.

### Check the setup

From the development machine, check both services and send a sample through the classifier.

```bash
curl http://127.0.0.1:5000/
curl http://127.0.0.1:5001/
curl -X POST http://127.0.0.1:5001/ml/analyze \
  -H 'Content-Type: application/json' \
  -d '{"text":"I feel tired after a busy week."}'
```

The first two requests return a MindBloom status message. The third returns JSON with fields including `mlPrediction`, `mlConfidence`, `keywords`, and `riskLevel`. To check the full path from Flutter, register or sign in, open the assessment center, and submit a free-text AI check-in.

## Backend API

The routes below use the `/api` prefix. For protected routes, send the JWT returned by registration or login in the `Authorization: Bearer <token>` header.

| Area | Example routes |
| --- | --- |
| Accounts | `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/auth/profile` |
| Assessments | `POST /api/assessment/phq9`, `POST /api/assessment/gad7`, `POST /api/assessment/quick`, `GET /api/assessment/history` |
| Text and behavior analysis | `POST /api/assessment/ml-analyze`, `POST /api/symptom/analyze`, `POST /api/behavior/analyze` |
| Weekly plans | `POST /api/plan/generate`, `GET /api/plan/active`, `PUT /api/plan/day/:dayNumber/complete` |
| Daily check-ins and progress | `POST /api/checkin/submit`, `GET /api/checkin/history`, `GET /api/progress/report`, `GET /api/activity/recent` |
| Chat | `POST /api/chat/message`, `GET /api/chat/history` |

## Machine learning

Flask cleans the input text, removes English stopwords, and transforms the remaining words with a TF-IDF vectorizer. A logistic regression classifier returns the label `normal` or `depression` in `mlPrediction`. The `mlConfidence` field is the predicted class probability expressed as a percentage. These labels describe how the model classifies text.

The same response includes two rule-based fields. `detectedIssue` uses keyword matches for depression, anxiety, sleep, and stress, with `general` as the fallback. `riskLevel` comes from the number of matches. Flask also exposes `POST /ml/phq9` and `POST /ml/gad7` for answer totals, `POST /ml/trend` for stress trends, and `POST /ml/sentiment` for word-list sentiment scoring.

### Retrain the classifier

The [training script](ml/notebooks/train_mental_health_model.py) reads the `text` and `label` columns from [the training dataset](ml/datasets/mental_health.csv), builds a vocabulary of up to 5,000 TF-IDF features, and uses an 80/20 train/test split. It prints accuracy and a classification report, then overwrites `ml/models/mental_health_model.pkl` and `ml/models/tfidf_vectorizer.pkl`.

Use the virtual environment created in step 1. The script also requires pandas and resolves its data and output paths relative to `ml/notebooks`.

```bash
cd ml
source .venv/bin/activate
python -m pip install pandas
cd notebooks
python train_mental_health_model.py
```

Restart Flask to load the newly saved model and vectorizer.

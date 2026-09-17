#include <ESP8266WiFi.h>
#include <FirebaseESP8266.h>
#include <NTPClient.h>
#include <WiFiUdp.h>

// ---------- Identifiants WiFi ----------
#define WIFI_SSID "SamsungA51"//"AQUATEC_HD2"     
#define WIFI_PASSWORD "helloB1907159-5"//"5210008499"

// ---------- Identifiants carte ----------
#define ESP_DEVICE_ID "esp_piscine_1"
#define ESP_DEVICE_NAME "Piscine principale"

// ---------- Identifiants Firebase ----------
#define FIREBASE_HOST "turbidity-sensor-41063-default-rtdb.europe-west1.firebasedatabase.app"
#define FIREBASE_AUTH "AIzaSyC5fkSJGWTSSaviJQrJGm1EMybZ-WYz8SY"

// ---------- Configuration NTP ----------
WiFiUDP ntpUDP;
NTPClient timeClient(ntpUDP, "pool.ntp.org", 3600, 60000); // UTC+1 (Tunisie)

FirebaseData firebaseData;
FirebaseAuth auth;
FirebaseConfig config;
FirebaseJson json;

const int turbidityPin = A0; // Pin analogique ESP8266

// ---------- Variables de la moyenne glissante ----------
// "Case mémoire" qui garde la moyenne courante entre les lectures
float memoryVoltage = 0;
int readCount = 0;                 // nombre de lectures effectuées depuis le dernier envoi
const int READINGS_BEFORE_SEND = 10; // après 10 lectures -> calcul + envoi

const unsigned long readInterval = 500; // intervalle entre 2 lectures (ms)
unsigned long lastRead = 0;

String status = "";

void setup() {
  Serial.begin(115200);
  Serial.println("ESP8266 Turbidity Sensor - Moyenne glissante");

  // ---------- Connexion WiFi ----------
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.print("Connexion au WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.print("WiFi connecté ! Adresse IP : ");
  Serial.println(WiFi.localIP());

  // ---------- Connexion Firebase ----------
  config.host = FIREBASE_HOST;
  config.signer.tokens.legacy_token = FIREBASE_AUTH;

  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // ---------- Démarrage NTP ----------
  timeClient.begin();
  timeClient.setTimeOffset(3600);
  Serial.println("NTP Client démarré");
}

void loop() {
  unsigned long now = millis();

  // On ne lit le capteur qu'une fois l'intervalle écoulé (évite de spammer l'ADC)
  if (now - lastRead >= readInterval) {
    lastRead = now;
    readAndAverage();
  }
}

/// Lit une valeur du capteur, la convertit en tension, et met à jour
/// la moyenne glissante stockée en mémoire selon le scénario :
///   - 1ère lecture  -> mémoire = valeur brute
///   - lectures suivantes -> mémoire = (mémoire + nouvelle valeur) / 2
/// Après READINGS_BEFORE_SEND lectures, calcule la turbidité finale
/// à partir de la moyenne et l'envoie sur Firebase.
void readAndAverage() {
  int sensorValue = analogRead(turbidityPin);
  float voltage = sensorValue * (3.3 / 1023.0);

  if (readCount == 0) {
    // 1ère lecture : on initialise la case mémoire
    memoryVoltage = voltage;
  } else {
    // Lectures suivantes : moyenne entre l'ancienne valeur en mémoire
    // et la nouvelle lecture, stockée dans la même case mémoire
    memoryVoltage = (memoryVoltage + voltage) / 2.0;
  }

  readCount++;

  Serial.print("Lecture #");
  Serial.print(readCount);
  Serial.print(" -> Voltage instantané: ");
  Serial.print(voltage, 3);
  Serial.print(" V | Moyenne en mémoire: ");
  Serial.print(memoryVoltage, 3);
  Serial.println(" V");

  // Après 10 lectures, on calcule la turbidité finale et on envoie
  if (readCount >= READINGS_BEFORE_SEND) {
    float finalTurbidity = computeTurbidity(memoryVoltage);
    determineStatus(finalTurbidity);

    Serial.println("=== Moyenne atteinte : envoi de la turbidité ===");
    Serial.print("Voltage moyen: ");
    Serial.print(memoryVoltage, 3);
    Serial.println(" V");
    Serial.print("Turbidity: ");
    Serial.print(finalTurbidity, 2);
    Serial.println(" NTU");
    Serial.print("Status: ");
    Serial.println(status);

    sendToFirebase(memoryVoltage, finalTurbidity);

    // Reset pour le prochain cycle de 10 lectures
    readCount = 0;
    memoryVoltage = 0;
  }
}

/// Calcule la turbidité (NTU) à partir d'une tension, avec le polynôme
/// de calibration DFRobot déjà utilisé dans le projet.
float computeTurbidity(float voltage) {
  return -1120.4 * sq(voltage) + 5742.3 * voltage - 4353.9;
}

/// Détermine le statut texte ("Eau claire", etc.) à partir de la turbidité.
void determineStatus(float turbidity) {
  if (turbidity < 1000.0) {
    status = "Eau très trouble";
  } else if (turbidity >= 1000.0 && turbidity < 1500.0) {
    status = "Eau légèrement trouble";
  } else if (turbidity >= 1500.0 && turbidity < 2000.0) {
    status = "Eau claire";
  } else {
    status = "Eau très claire";
  }
}

/// Envoie la turbidité moyennée (calculée sur 10 lectures) vers Firebase.
void sendToFirebase(float voltage, float turbidity) {
  if (!Firebase.ready()) {
    Serial.println("Firebase non prêt");
    return;
  }

  float turbidity_scaled = mapFloat(turbidity, 100.0, 3000.0, 5.0, 0.1);

  json.clear();
  json.set("device_id", ESP_DEVICE_ID);
  json.set("device_name", ESP_DEVICE_NAME);
  json.set("ip_address", WiFi.localIP().toString());
  json.set("mac_address", WiFi.macAddress());
  json.set("time", getFormattedDateTime());
  json.set("voltage", voltage);
  json.set("turbidity", turbidity);
  json.set("turbidity_scaled", turbidity_scaled);
  json.set("status", status);
  json.set("wifi_rssi", WiFi.RSSI());
  json.set("wifi_status", "Connected");

  String path = "/devices/" + String(ESP_DEVICE_ID);

  if (Firebase.updateNode(firebaseData, path, json)) {
    Serial.println("*******************************");
    Serial.println("Données envoyées avec succès");
    Serial.print("Device ID : ");
    Serial.println(ESP_DEVICE_ID);
    Serial.print("Chemin Firebase : ");
    Serial.println(path);
    Serial.println("********************************");
  } else {
    Serial.print("Erreur Firebase : ");
    Serial.println(firebaseData.errorReason());
  }
}

// --- Fonction de mise à l'échelle ---
float mapFloat(float x, float in_min, float in_max, float out_min, float out_max) {
  return (x - in_min) * (out_max - out_min) / (in_max - in_min) + out_min;
}

// --- Fonction de calibration (appelée manuellement si besoin) ---
void calibrateSensor(float standardNTU) {
  int sum = 0;
  for (int i = 0; i < 10; i++) {
    sum += analogRead(turbidityPin);
    delay(10);
  }
  float avgVoltage = (sum / 10.0) * (3.3 / 1023.0);

  Serial.print("Calibration Voltage for ");
  Serial.print(standardNTU);
  Serial.print(" NTU: ");
  Serial.println(avgVoltage, 3);
}

String getFormattedDateTime() {
  timeClient.update();

  time_t rawTime = timeClient.getEpochTime();
  struct tm *timeinfo = localtime(&rawTime);

  char buffer[40];
  sprintf(buffer, "%02d/%02d/%04d %02d:%02d:%02d",
          timeinfo->tm_mday,
          timeinfo->tm_mon + 1,
          timeinfo->tm_year + 1900,
          timeinfo->tm_hour,
          timeinfo->tm_min,
          timeinfo->tm_sec);

  return String(buffer);
}

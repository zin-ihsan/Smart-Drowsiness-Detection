
#include <Arduino.h>
#include <Wire.h>
#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <BLEDevice.h>
#include <BLEUtils.h>
#include <BLEServer.h>

#include "model3.h"

#define SERVICE_UUID "80081f56-4cd9-4ddf-b6a7-9e6a4c390d09"
#define CHAR_UUID_TX "0bf25e6c-e637-4525-bfb8-1e90b6319e5b"
#define CHAR_UUID_RX "bde7e756-dafc-4f89-9142-9c3fc2035031"

#define SAMPLE_DELAY_MS 10
#define WINDOW_SIZE 100
#define TCRT_PIN A1
#define CLOSED_DELTA_TH 5
#define VOTE_WINDOW 3

BLECharacteristic* txChar;
bool deviceConnected = false;

Adafruit_MPU6050 mpu;
Eloquent::ML::Port::RandomForest rf;

const float SCALER_MEAN[6] = {
  0.704007366, 3134.0175, 36.4887009,
  0.102535317, 0.578981949, 0.116844997
};

const float SCALER_STD[6] = {
  0.21410885, 700.68449, 46.2870756,
  0.18001976, 0.925444709, 0.160366025
};

int adcBuffer[WINDOW_SIZE], bufIdx = 0, prevADC = 0;
int closedSamples = 0, maxDelta = 0;
long sumADC = 0;
float sumAccMag = 0, sumSqAccMag = 0;
float maxAccMag = -1000, minAccMag = 1000;
float sumGyroMag = 0, sumSqGyroMag = 0;

int predHistory[VOTE_WINDOW], predIdx = 0;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer*) override {
    deviceConnected = true;
    Serial.println("[BLE] Device CONNECTED");
  }

  void onDisconnect(BLEServer* s) override {
    deviceConnected = false;
    Serial.println("[BLE] Device DISCONNECTED");
    s->startAdvertising();
  }
};

class RxCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* c) override {
    Serial.print("[BLE] RX: ");
    Serial.println(c->getValue().c_str());
  }
};

void resetWindow() {
  bufIdx = 0;
  prevADC = 0;
  closedSamples = 0;
  maxDelta = 0;
  sumADC = 0;
  sumAccMag = sumSqAccMag = 0;
  maxAccMag = -1000;
  minAccMag = 1000;
  sumGyroMag = sumSqGyroMag = 0;
}

int majorityVote() {
  int c[3] = {0, 0, 0};

  for (int i = 0; i < VOTE_WINDOW; i++) {
    if (predHistory[i] >= 0 && predHistory[i] < 3)
      c[predHistory[i]]++;
  }

  if (c[1] >= c[0] && c[1] >= c[2]) return 1;
  if (c[2] >= c[0] && c[2] >= c[1]) return 2;

  return 0;
}

const char* labelName(int id) {
  if (id == 1) return "Drowsy";
  if (id == 2) return "GlassesRemoved";
  return "Normal";
}

void setup() {
  Serial.begin(921600);
  delay(1000);
  Serial.println("\n=== ESP32 START (BLE ONLY) ===");

  analogReadResolution(12);
  analogSetPinAttenuation(TCRT_PIN, ADC_11db);

  Wire.begin();

  if (!mpu.begin()) {
    Serial.println("[IMU] MPU6050 FAIL");
    while (1);
  }

  Serial.println("[IMU] MPU6050 OK");

  BLEDevice::init("VigiLens");

  BLEServer* server = BLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());

  BLEService* service = server->createService(SERVICE_UUID);

  txChar = service->createCharacteristic(
    CHAR_UUID_TX,
    BLECharacteristic::PROPERTY_NOTIFY | BLECharacteristic::PROPERTY_READ
  );

  BLECharacteristic* rxChar = service->createCharacteristic(
    CHAR_UUID_RX,
    BLECharacteristic::PROPERTY_WRITE
  );

  rxChar->setCallbacks(new RxCallbacks());

  service->start();

  BLEDevice::getAdvertising()->addServiceUUID(SERVICE_UUID);
  BLEDevice::startAdvertising();

  Serial.println("[BLE] Advertising...");
}

void loop() {
  int adc = analogRead(TCRT_PIN);
  adcBuffer[bufIdx] = adc;
  sumADC += adc;

  int d = abs(adc - prevADC);

  if (d > maxDelta) maxDelta = d;
  if (d < CLOSED_DELTA_TH) closedSamples++;

  prevADC = adc;

  sensors_event_t a, g, t;
  mpu.getEvent(&a, &g, &t);

  float accMag = sqrt(
    a.acceleration.x * a.acceleration.x +
    a.acceleration.y * a.acceleration.y +
    a.acceleration.z * a.acceleration.z
  );

  sumAccMag += accMag;
  sumSqAccMag += accMag * accMag;
  maxAccMag = max(maxAccMag, accMag);
  minAccMag = min(minAccMag, accMag);

  float gyroMag = sqrt(
    g.gyro.x * g.gyro.x +
    g.gyro.y * g.gyro.y +
    g.gyro.z * g.gyro.z
  );

  sumGyroMag += gyroMag;
  sumSqGyroMag += gyroMag * gyroMag;

  bufIdx++;

  if (bufIdx >= WINDOW_SIZE) {
    Serial.println("\n[WINDOW] Processing...");

    float meanADC = sumADC / WINDOW_SIZE;
    float ss = 0;

    for (int i = 0; i < WINDOW_SIZE; i++) {
      float x = adcBuffer[i] - meanADC;
      ss += x * x;
    }

    float stdADC = sqrt(ss / WINDOW_SIZE);
    float perclos = (float)closedSamples / WINDOW_SIZE;
    float accRange = maxAccMag - minAccMag;

    float stdAccMag = sqrt(
      (sumSqAccMag / WINDOW_SIZE) -
      pow(sumAccMag / WINDOW_SIZE, 2)
    );

    float stdGyroMag = sqrt(
      (sumSqGyroMag / WINDOW_SIZE) -
      pow(sumGyroMag / WINDOW_SIZE, 2)
    );

    float feat[6] = {
      perclos,
      (float)maxDelta,
      stdADC,
      stdGyroMag,
      accRange,
      stdAccMag
    };

    float fs[6];

    for (int i = 0; i < 6; i++) {
      fs[i] = (feat[i] - SCALER_MEAN[i]) / SCALER_STD[i];
    }

    int p = rf.predict(fs);

    predHistory[predIdx] = p;
    predIdx = (predIdx + 1) % VOTE_WINDOW;

    int finalPred = majorityVote();

    Serial.print("[ML] Prediction: ");
    Serial.println(labelName(finalPred));

    if (deviceConnected) {
      char msg[160];

      snprintf(msg, sizeof(msg),
        "%.3f,%d,%.2f,%.4f,%.4f,%.4f,%s",
        perclos, maxDelta, stdADC,
        stdGyroMag, accRange, stdAccMag,
        labelName(finalPred)
      );

      txChar->setValue(msg);
      txChar->notify();

      Serial.println("[BLE] Notify sent");
    } else {
      Serial.println("[BLE] No device connected");
    }

    resetWindow();
  }

  delay(SAMPLE_DELAY_MS);
}

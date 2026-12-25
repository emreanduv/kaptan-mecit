// Şut serisi: 10 atak, 3'e 3 + kaleci. Kural, yapay oyuncular, kamera, tekrar ve ses burada.
#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/Pawn.h"
#include "KmOyuncu.h"
#include "KmTop.h"
#include "KmOyun.generated.h"

UENUM() enum class EKmAsama : uint8 { Karsilama, Hazir, Oyun, Sonuc, Tekrar, Bitti };

UCLASS() class KAPTANMECIT_API AKmPawn : public APawn
{
	GENERATED_BODY()
public:
	AKmPawn();
	UPROPERTY() TObjectPtr<class UCameraComponent> Kamera;
};

UCLASS() class KAPTANMECIT_API AKmHUD : public AHUD
{
	GENERATED_BODY()
public:
	virtual void DrawHUD() override;
private:
	UPROPERTY() TObjectPtr<class UFont> Font;
	void Yazi(const FString& M, double X, double Y, int32 Boy, FLinearColor R, double Hiza = 0, bool bKalin = true);
	void Kutu(double X, double Y, double G, double H, FLinearColor R);
};

struct FKmGirdi { FVector2D Yon = FVector2D::ZeroVector; bool bDepar = false, bSut = false, bPas = false, bTamam = false, bBastan = false, bKamera = false, bGrafik = false; };

UCLASS() class KAPTANMECIT_API AKmOyun : public AGameModeBase
{
	GENERATED_BODY()
public:
	AKmOyun();
	virtual void BeginPlay() override;
	virtual void Tick(float dt) override;

	static constexpr int32 AtakSayisi = 10;
	EKmAsama Asama = EKmAsama::Karsilama; double AsamaT = 0, AtakT = 0, Guc = 0; bool bGucDolu = false;
	int32 Atak = 0, Gol = 0; TArray<int8> Sonuclar; FString Mesaj, AltMesaj;
	FVector2D Nisan = FVector2D::ZeroVector; bool bKolla = false, bGuzel = false, bTekrarda = false;
	UPROPERTY() TObjectPtr<AKmOyuncu> Ben;
	const Km::FTop& TopAl() const { return Top; }
	static constexpr double Sure = 25;
private:
	UPROPERTY() TArray<TObjectPtr<AKmOyuncu>> Hepsi;
	UPROPERTY() TArray<TObjectPtr<AKmOyuncu>> Biz;
	UPROPERTY() TArray<TObjectPtr<AKmOyuncu>> Onlar;
	UPROPERTY() TObjectPtr<AKmOyuncu> Kaleci;
	UPROPERTY() TObjectPtr<AKmOyuncu> Sahip;
	UPROPERTY() TObjectPtr<AKmOyuncu> SonVuran;
	UPROPERTY() TObjectPtr<AActor> TopAktor;
	UPROPERTY() TObjectPtr<class UAudioComponent> Ugultu;
	UPROPERTY() TObjectPtr<class UMaterialParameterCollection> Tribun;

	Km::FTop Top; FQuat TopDon = FQuat::Identity; double VurusT = 9, Tepki = 0, Coskun = 0;
	bool bSutBekler = false, bPasBekler = false, bSutYolda = false, bKaleciKarar = false, bKurtarir = false, bKaleciBitti = false, bSutBasili = false, bPasBasili = false;
	int32 OnceDirek = 0; FVector Hedef = FVector::ZeroVector; double VurusHiz = 0; FVector SutYer; double SutSure = 0;
	FKmGirdi G, Eski; FVector KamYer = FVector(0, -2000, 900), KamBak = FVector::ZeroVector; double KamFov = 60; bool bKamIlk = true, bYayin = false;
	FRandomStream Rast;

	struct FAnKare { TArray<FKmAn> K; FVector T; FQuat D; }; TArray<FAnKare> Iz; double IzT = 0, TekrarT = 0; int32 GolIz = 0;

	// otomatik oyuncu (sınama): -KmOtomatik
	bool bOto = false; double OtoSut = 0, OtoYan = 0, OtoGuc = 0, OtoUzak = 0, SaatToplam = 0; int32 OtoKurtaris = 0, OtoAut = 0, OtoKayip = 0, OtoEkran = 0, OtoPas = 0, OtoAtak = -1;

	void Oku(double dt); void OtoOyna(double dt);
	void AtakKur(); void AtakBit(int8 Sonuc, const FString& M, const FString& Alt);
	void OyunAdim(double dt); void Saldiri(double dt); void Savunma(double dt); void KaleciAdim(double dt); void TopAdim(double dt);
	void Sut(); void PasVer(); AKmOyuncu* PasHedefi() const;
	void Kamera(double dt); void Cal(const TCHAR* Ad, float Ses = 1); void Grafik(); void Kaydet(double dt); void TekrarAdim(double dt); void TopCiz(double dt);
	FVector2D DunyaYon(FVector2D Ekran) const;
};

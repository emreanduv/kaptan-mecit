// Oyuncu: gövde + KM3'ün kendi hareket klipleri (Content/KM/Veri/hareket.json). İskelet her karede C++'ta duruşa sokulur.
#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KmOyuncu.generated.h"

struct FKmKlip
{
	TArray<TArray<FQuat>> Kare; TArray<float> KokY, Yan;
	float Sure = 1, Fps = 30, Hiz = 1, Adim = 1, Temas = .5f;
	void Ornek(double Evre, bool bDongu, TArray<FQuat>& Q, double& Y) const;
	double YanAl(double Evre) const;
};

UENUM() enum class EKmDurum : uint8 { Kos, Vur, Pas, Kay, Plonjon, Tut, Elde, Sevinc, Uzgun };

// tekrar için bir anlık duruş
struct FKmAn { FVector2D Yer; double Yaw = 0, KokY = 0; TArray<FQuat> Q; };

UCLASS()
class KAPTANMECIT_API AKmOyuncu : public AActor
{
	GENERATED_BODY()
public:
	AKmOyuncu();
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "KM") TObjectPtr<class UPoseableMeshComponent> Govde;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "KM") int32 Takim = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "KM") int32 No = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "KM") FString Isim;
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "KM") bool bKaleci = false;

	FVector2D Yer = FVector2D::ZeroVector, Hiz = FVector2D::ZeroVector, Yon = FVector2D(0, -1);
	EKmDurum Durum = EKmDurum::Kos; double DurumT = 0;
	double Temas = 0;          // topa sahip olanın yanında geçen süre
	double Bekle = 0;          // müdahale arası / sendeleme (sn)
	// plonjon
	double PlonjonVaris = .5, PlonjonIlkX = 0, PlonjonSonX = 0; int32 PlonjonYan = 1;

	void Koy(FVector2D P, FVector2D Y);
	void Gec(EKmDurum D) { Durum = D; DurumT = 0; }
	void Kosu(FVector2D HedefHiz, double Ivme, double dt);
	void Bak(FVector2D Y, double Hizi, double dt);
	void Poz(double dt);
	void AnAl(FKmAn& A) const;
	void AnKoy(const FKmAn& A, const FKmAn& B, double t);
	static const FKmKlip* Klip(const TCHAR* Ad);
	static bool KlipleriYukle();
private:
	double Evre = 0, Egim = 0, SonYaw = 0, SonKokY = 0, Saat = 0; bool bIlk = true;
	TArray<FQuat> Son; TArray<int32> KemikNo;
	void Bas(const TArray<FQuat>& Q, double KokY);
};

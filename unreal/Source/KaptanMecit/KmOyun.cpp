#include "KmOyun.h"
#include "Camera/CameraComponent.h"
#include "Camera/PlayerCameraManager.h"
#include "Components/AudioComponent.h"
#include "Components/PoseableMeshComponent.h"
#include "Engine/Canvas.h"
#include "Engine/Font.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/GameUserSettings.h"
#include "GameFramework/PlayerController.h"
#include "Engine/Engine.h"
#include "InputCoreTypes.h"
#include "Kismet/GameplayStatics.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Materials/MaterialParameterCollection.h"
#include "Materials/MaterialParameterCollectionInstance.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Sound/SoundWave.h"
#include "Styling/CoreStyle.h"
#include "UnrealClient.h"

DEFINE_LOG_CATEGORY_STATIC(LogKm, Log, All);
using namespace Km;
static const FVector2D KaleOrta(0, KaleY);
static FVector2D Yatay(const FVector& V) { return FVector2D(V.X, V.Y); }

AKmPawn::AKmPawn() { Kamera = CreateDefaultSubobject<UCameraComponent>(TEXT("Kamera")); SetRootComponent(Kamera); Kamera->bConstrainAspectRatio = false; }

AKmOyun::AKmOyun() { PrimaryActorTick.bCanEverTick = true; DefaultPawnClass = AKmPawn::StaticClass(); HUDClass = AKmHUD::StaticClass(); }

void AKmOyun::BeginPlay()
{
	Super::BeginPlay();
	for (TActorIterator<AKmOyuncu> It(GetWorld()); It; ++It) { Hepsi.Add(*It); if (It->bKaleci) Kaleci = *It; else (It->Takim == 0 ? Biz : Onlar).Add(*It); }
	Hepsi.Sort([](const AKmOyuncu& A, const AKmOyuncu& B) { return A.No < B.No; });
	TArray<AActor*> L; UGameplayStatics::GetAllActorsWithTag(this, TEXT("KmTop"), L); if (L.Num()) TopAktor = L[0];
	Tribun = LoadObject<UMaterialParameterCollection>(nullptr, TEXT("/Game/KM/M/MPC_Tribun.MPC_Tribun"));
	int32 Tohum = FMath::Rand(); FParse::Value(FCommandLine::Get(), TEXT("KmTohum="), Tohum); Rast.Initialize(Tohum);
	bOto = FParse::Param(FCommandLine::Get(), TEXT("KmOtomatik")); bGuzel = FParse::Param(FCommandLine::Get(), TEXT("KmGuzel"));
	const bool bVeri = AKmOyuncu::KlipleriYukle();
	UE_LOG(LogKm, Display, TEXT("KMOYUN hazır: biz %d onlar %d kaleci %d top %d klip %d tohum %d"), Biz.Num(), Onlar.Num(), Kaleci != nullptr, TopAktor != nullptr, bVeri, Tohum);
	if (USoundWave* S = LoadObject<USoundWave>(nullptr, TEXT("/Game/KM/Ses/ugultu.ugultu"))) { S->bLooping = true; Ugultu = UGameplayStatics::SpawnSound2D(this, S, .5f); }
	if (APlayerController* PC = GetWorld()->GetFirstPlayerController()) { PC->SetInputMode(FInputModeGameOnly()); PC->bShowMouseCursor = false; }
#if !WITH_EDITOR
	int32 Gen = 0; if (!FParse::Value(FCommandLine::Get(), TEXT("ResX="), Gen))      // pencere: 1600x900, dikey eşitleme açık
		if (UGameUserSettings* A = GEngine ? GEngine->GetGameUserSettings() : nullptr) { A->SetScreenResolution(FIntPoint(1600, 900)); A->SetFullscreenMode(EWindowMode::Windowed); A->SetVSyncEnabled(true); A->ApplyResolutionSettings(false); A->ApplyNonResolutionSettings(); }
#endif
	Grafik();
	if (!Biz.Num() || !Onlar.Num() || !Kaleci || !TopAktor || !bVeri) { UE_LOG(LogKm, Error, TEXT("KMOYUN sahne eksik")); SetActorTickEnabled(false); return; }
	AtakKur(); Asama = EKmAsama::Karsilama; AsamaT = 0;
}

void AKmOyun::Grafik()
{
	auto K = [&](const TCHAR* C) { UKismetSystemLibrary::ExecuteConsoleCommand(this, C); };
	if (FParse::Param(FCommandLine::Get(), TEXT("KmAyarYok"))) return;
	K(bGuzel ? TEXT("r.ScreenPercentage 70") : TEXT("r.ScreenPercentage 50"));
	K(bGuzel ? TEXT("r.VolumetricFog 1") : TEXT("r.VolumetricFog 0"));
	K(TEXT("r.DynamicGlobalIlluminationMethod 0"));      // Lumen bu sahnede 1080p M2 Pro'da oynanmayacak kadar ağır
	K(TEXT("r.ReflectionMethod 0"));
	K(bGuzel ? TEXT("r.Nanite.MaxPixelsPerEdge 1") : TEXT("r.Nanite.MaxPixelsPerEdge 2"));
	K(bGuzel ? TEXT("r.Shadow.Virtual.SMRT.RayCountLocal 8") : TEXT("r.Shadow.Virtual.SMRT.RayCountLocal 4"));
	K(bGuzel ? TEXT("r.TranslucencyLightingVolume 1") : TEXT("r.TranslucencyLightingVolume 0"));
	K(bGuzel ? TEXT("r.MotionBlurQuality 3") : TEXT("r.MotionBlurQuality 0"));
	K(bGuzel ? TEXT("r.Shadow.Virtual.ResolutionLodBiasLocal 0") : TEXT("r.Shadow.Virtual.ResolutionLodBiasLocal 1"));
	TArray<AActor*> Cim; UGameplayStatics::GetAllActorsWithTag(this, TEXT("KmCim"), Cim); for (AActor* A : Cim) A->SetActorHiddenInGame(!bGuzel);      // yapraklar düşük çözünürlükte beneklenir
	K(TEXT("r.MotionBlur.Amount 0.25")); K(TEXT("DisableAllScreenMessages"));
	FString Ek; if (FParse::Value(FCommandLine::Get(), TEXT("KmEk="), Ek, false)) { TArray<FString> L; Ek.ParseIntoArray(L, TEXT("|")); for (const FString& C : L) K(*C.Replace(TEXT("~"), TEXT(" "))); }      // ölçüm denemeleri
}

void AKmOyun::Cal(const TCHAR* Ad, float Ses)
{
	if (USoundWave* S = LoadObject<USoundWave>(nullptr, *FString::Printf(TEXT("/Game/KM/Ses/%s.%s"), Ad, Ad))) UGameplayStatics::PlaySound2D(this, S, Ses);
}

// ---------- girdi ----------
void AKmOyun::Oku(double dt)
{
	Eski = G; G = FKmGirdi();
	APlayerController* P = GetWorld()->GetFirstPlayerController();
	if (bOto)
	{
		OtoOyna(dt); if (!P || !FParse::Param(FCommandLine::Get(), TEXT("KmTus"))) return;
		auto Tus = [&](FKey K, bool b) { if (P->IsInputKeyDown(K) != b) P->InputKey(FInputKeyEventArgs::CreateSimulated(K, b ? IE_Pressed : IE_Released, b ? 1.f : 0.f)); };
		Tus(EKeys::W, G.Yon.Y > .35); Tus(EKeys::S, G.Yon.Y < -.35); Tus(EKeys::D, G.Yon.X > .35); Tus(EKeys::A, G.Yon.X < -.35); Tus(EKeys::LeftShift, G.bDepar); Tus(EKeys::SpaceBar, G.bSut || G.bTamam); Tus(EKeys::E, G.bPas); G = FKmGirdi();
	}
	if (!P) return;
	auto T = [&](FKey K) { return P->IsInputKeyDown(K); };
	FVector2D E((T(EKeys::D) || T(EKeys::Right) || T(EKeys::Gamepad_DPad_Right)) - (T(EKeys::A) || T(EKeys::Left) || T(EKeys::Gamepad_DPad_Left)),
		(T(EKeys::W) || T(EKeys::Up) || T(EKeys::Gamepad_DPad_Up)) - (T(EKeys::S) || T(EKeys::Down) || T(EKeys::Gamepad_DPad_Down)));
	const FVector2D C(P->GetInputAnalogKeyState(EKeys::Gamepad_LeftX), P->GetInputAnalogKeyState(EKeys::Gamepad_LeftY));
	if (C.Size() > .2) E = C;
	if (E.Size() > 1) E.Normalize();
	G.Yon = E;
	G.bDepar = T(EKeys::LeftShift) || T(EKeys::RightShift) || T(EKeys::Gamepad_RightTrigger) || T(EKeys::Gamepad_RightShoulder);
	G.bSut = T(EKeys::SpaceBar) || T(EKeys::Gamepad_FaceButton_Right) || T(EKeys::Gamepad_FaceButton_Left);
	G.bPas = T(EKeys::E) || T(EKeys::Gamepad_FaceButton_Bottom);
	G.bTamam = T(EKeys::SpaceBar) || T(EKeys::Enter) || T(EKeys::Gamepad_FaceButton_Bottom);
	G.bBastan = T(EKeys::R) || T(EKeys::Gamepad_Special_Right);
	G.bKamera = T(EKeys::C) || T(EKeys::Gamepad_FaceButton_Top);
	G.bGrafik = T(EKeys::G);
	if (T(EKeys::Escape)) UKismetSystemLibrary::QuitGame(this, P, EQuitPreference::Quit, false);
}

void AKmOyun::OtoOyna(double dt)
{
	if (Asama == EKmAsama::Karsilama) { G.bTamam = AsamaT > 1; return; }
	if (Asama != EKmAsama::Oyun || !Ben) return;
	if (Sahip != Ben) return;      // topa kendiliğinden koşar
	if (OtoAtak != Atak) { OtoAtak = Atak; OtoUzak = Rast.FRandRange(11, 21); OtoYan = Rast.FRandRange(-1, 1); OtoGuc = Rast.FRandRange(.25, .8); OtoPas = Rast.FRand() < .5 ? 1 : 0; }
	const FVector2D P = Ben->Yer; FVector2D H = (FVector2D(OtoYan * 7, KaleY + 6) - P).GetSafeNormal();
	AKmOyuncu* Y = nullptr; double En = 99; for (AKmOyuncu* O : Onlar) { const double D = FVector2D::Distance(O->Yer, P); if (D < En) { En = D; Y = O; } }
	if (Y && En < 3) { const FVector2D K = (P - Y->Yer).GetSafeNormal(); H = (H + K * .9).GetSafeNormal(); }
	G.bDepar = En > 4;
	const double U = FVector2D::Distance(P, KaleOrta);
	if (Sahip == Ben && OtoPas == 1 && AtakT > 1.4) { G.bPas = true; OtoPas = 2; }
	const bool bSutZamani = Sahip == Ben && (U < OtoUzak || (En < 1.6 && U < 24));
	if (bSutZamani || Guc > 0) { G.bSut = Guc < OtoGuc; H = FVector2D(OtoYan, -.35).GetSafeNormal(); }
	const FVector2D On = DunyaYon(FVector2D(0, 1)), Sag = DunyaYon(FVector2D(1, 0)); G.Yon = FVector2D(H | Sag, H | On);
}

FVector2D AKmOyun::DunyaYon(FVector2D E) const
{
	FVector2D On = Yatay(KamBak - KamYer).GetSafeNormal(); if (On.IsNearlyZero()) On = FVector2D(0, -1);
	return On * E.Y + FVector2D(-On.Y, On.X) * E.X;
}

// ---------- atak ----------
void AKmOyun::AtakKur()
{
	const double X = Rast.FRandRange(-13, 13), Y = Rast.FRandRange(-22, -17), S = X > 0 ? -1 : 1;
	Top = FTop(); Ben = Biz[Rast.RandRange(0, Biz.Num() - 1)]; Sahip = Ben; SonVuran = nullptr;
	Ben->Koy(FVector2D(X, Y), FVector2D(-X * .02, -1));
	int32 n = 0; for (AKmOyuncu* O : Biz) if (O != Ben) { O->Koy(FVector2D(X + S * (n ? 21 : 11) + Rast.FRandRange(-2, 2), Y - (n ? 7 : 3)), FVector2D(0, -1)); n++; }
	const double SX[3] = { X * .55, X * .25 + S * 7, X * .1 + S * 14 }, SY[3] = { Y - 13, Y - 15, Y - 14 };
	for (int32 i = 0; i < Onlar.Num(); i++) Onlar[i]->Koy(FVector2D(SX[i % 3] + Rast.FRandRange(-1.5, 1.5), SY[i % 3]), FVector2D(0, 1));
	Kaleci->Koy(FVector2D(X * .06, KaleY + 1.2), FVector2D(0, 1));
	Top.P = FVector(X, Y - .6, TopR); Guc = 0; bGucDolu = bSutBekler = bPasBekler = bSutYolda = bKaleciKarar = bKaleciBitti = false; bSutBasili = bPasBasili = true; VurusT = 9; OnceDirek = 0;
	AtakT = 0; AsamaT = 0; Asama = EKmAsama::Hazir; Mesaj = FString::Printf(TEXT("%d. ATAK"), Atak + 1); AltMesaj.Reset(); Iz.Reset(); IzT = 0; GolIz = 0; bTekrarda = false; bKamIlk = true; Coskun = .05;
	for (AKmOyuncu* O : Hepsi) O->Poz(1.0 / 60);
}

void AKmOyun::AtakBit(int8 S, const FString& M, const FString& Alt)
{
	if (Asama != EKmAsama::Oyun) return;
	Asama = EKmAsama::Sonuc; AsamaT = 0; Mesaj = M; AltMesaj = Alt; Sonuclar.Add(S); Atak++; Guc = 0; bSutBekler = bPasBekler = false; GolIz = Iz.Num();
	if (S == 1)
	{
		Gol++; Coskun = 1; Cal(TEXT("gol"), 1); Cal(TEXT("file"), .8f);
		for (AKmOyuncu* O : Biz) O->Gec(EKmDurum::Sevinc);
		for (AKmOyuncu* O : Onlar) if (O->Durum == EKmDurum::Kos) O->Gec(EKmDurum::Uzgun);
	}
	else { Coskun = .15; if (S == 2 || S == 3) Cal(TEXT("ooo2"), .8f); else Cal(TEXT("islik"), .5f); for (AKmOyuncu* O : Biz) if (O->Durum == EKmDurum::Kos) O->Gec(EKmDurum::Uzgun); }
	if (S == 2) OtoKurtaris++; else if (S == 3) OtoAut++; else if (S == 0) OtoKayip++;
	UE_LOG(LogKm, Display, TEXT("KMOYUN atak %d: %s | %s | %.1f sn top (%.2f %.2f %.2f) hız %.1f m/sn"), Atak, *M, *Alt, AtakT, Top.P.X, Top.P.Y, Top.P.Z, VurusHiz);
}

// ---------- ana döngü ----------
void AKmOyun::Tick(float fdt)
{
	Super::Tick(fdt);
	const double dt = FMath::Min((double)fdt, .05); AsamaT += dt; SaatToplam += dt;
	Oku(dt);
	auto Bas = [&](bool FKmGirdi::* B) { return G.*B && !(Eski.*B); };
	if (Bas(&FKmGirdi::bKamera)) { bYayin = !bYayin; bKamIlk = true; }
	if (Bas(&FKmGirdi::bGrafik)) { bGuzel = !bGuzel; Grafik(); }
	if (Bas(&FKmGirdi::bBastan) && Asama != EKmAsama::Karsilama) { Atak = Gol = 0; Sonuclar.Reset(); AtakKur(); }
	switch (Asama)
	{
	case EKmAsama::Karsilama: if (Bas(&FKmGirdi::bTamam)) { AtakKur(); } break;
	case EKmAsama::Hazir: if (AsamaT > .9) { Asama = EKmAsama::Oyun; AsamaT = 0; Mesaj.Reset(); } break;
	case EKmAsama::Oyun: AtakT += dt; OyunAdim(dt); Kaydet(dt); break;
	case EKmAsama::Sonuc:
	{
		OyunAdim(dt); Kaydet(dt);
		const bool bGolmu = Sonuclar.Last() == 1;
		if (AsamaT > (bGolmu ? 3.4 : 2.3) || (AsamaT > .8 && Bas(&FKmGirdi::bTamam)))
		{
			if (bGolmu && Iz.Num() > 60) { Asama = EKmAsama::Tekrar; AsamaT = 0; TekrarT = FMath::Max(0, GolIz - 100); bTekrarda = true; bKamIlk = true; Mesaj = TEXT("TEKRAR"); }
			else if (Atak >= AtakSayisi) { Asama = EKmAsama::Bitti; AsamaT = 0; }
			else AtakKur();
		}
		break;
	}
	case EKmAsama::Tekrar:
		TekrarAdim(dt);
		if (TekrarT >= FMath::Min(Iz.Num() - 2, GolIz + 35) || (AsamaT > .3 && Bas(&FKmGirdi::bTamam))) { bTekrarda = false; bKamIlk = true; if (Atak >= AtakSayisi) { Asama = EKmAsama::Bitti; AsamaT = 0; } else AtakKur(); }
		break;
	case EKmAsama::Bitti:
		if (bOto && AsamaT > 1.5)
		{
			UE_LOG(LogKm, Display, TEXT("KMOYUN SERI gol %d kurtaris %d aut %d kayip %d / %d"), Gol, OtoKurtaris, OtoAut, OtoKayip, Atak);
			UKismetSystemLibrary::QuitGame(this, nullptr, EQuitPreference::Quit, false); SetActorTickEnabled(false); return;
		}
		if (AsamaT > 1 && Bas(&FKmGirdi::bTamam)) { Atak = Gol = 0; Sonuclar.Reset(); AtakKur(); }
		break;
	}
	if (Asama == EKmAsama::Karsilama || Asama == EKmAsama::Hazir || Asama == EKmAsama::Bitti) for (AKmOyuncu* O : Hepsi) O->Poz(dt);
	TopCiz(dt); Kamera(dt);
	if (Tribun) if (UMaterialParameterCollectionInstance* I = GetWorld()->GetParameterCollectionInstance(Tribun)) I->SetScalarParameterValue(TEXT("Gol"), Coskun);
	if (Asama != EKmAsama::Sonuc && Asama != EKmAsama::Tekrar) Coskun = FMath::Max(.05, Coskun - dt * .3);
	if (Ugultu) Ugultu->SetVolumeMultiplier(.4f + .5f * Coskun + (bKolla ? .2f : 0));
	double Ara; if (FParse::Value(FCommandLine::Get(), TEXT("KmEkran="), Ara) && SaatToplam > OtoEkran * Ara) { OtoEkran++; FScreenshotRequest::RequestScreenshot(FString::Printf(TEXT("km_%03d.png"), OtoEkran), true, false); }
}

void AKmOyun::OyunAdim(double dt)
{
	const bool bCanli = Asama == EKmAsama::Oyun;
	VurusT += dt;
	Saldiri(dt); Savunma(dt); KaleciAdim(dt);
	// oyuncular iç içe girmez
	for (int32 i = 0; i < Hepsi.Num(); i++) for (int32 j = i + 1; j < Hepsi.Num(); j++)
	{
		AKmOyuncu *A = Hepsi[i], *B = Hepsi[j]; FVector2D D = B->Yer - A->Yer; const double L = D.Size();
		if (L < .62 && L > 1e-3 && A->Durum != EKmDurum::Plonjon && B->Durum != EKmDurum::Plonjon) { D *= (.62 - L) * .5 / L; A->Yer -= D; B->Yer += D; }
	}
	for (AKmOyuncu* O : Hepsi) O->Poz(dt);
	const int32 N = FMath::Max(1, FMath::CeilToInt(dt * 240)); for (int32 i = 0; i < N; i++) TopAdim(dt / N);
	if (bCanli && AtakT > Sure && Asama == EKmAsama::Oyun && !bSutYolda) AtakBit(0, TEXT("SÜRE BİTTİ"), TEXT("25 saniye içinde şut çekmelisin"));
}

AKmOyuncu* AKmOyun::PasHedefi() const
{
	const FVector2D Y = G.Yon.Size() > .3 ? DunyaYon(G.Yon).GetSafeNormal() : Ben->Yon; AKmOyuncu* En = nullptr; double P = -9;
	for (AKmOyuncu* O : Biz) if (O != Ben) { const FVector2D D = O->Yer - Ben->Yer; const double S = (D.GetSafeNormal() | Y) - D.Size() * .012; if (S > P) { P = S; En = O; } }
	return En;
}

void AKmOyun::Saldiri(double dt)
{
	const bool bCanli = Asama == EKmAsama::Oyun;
	bKolla = bCanli && FVector2D::Distance(Yatay(Top.P), KaleOrta) < 22;
	if (!bCanli)
	{
		const bool bG = Sonuclar.Num() && Sonuclar.Last() == 1; int32 n = 0;
		for (AKmOyuncu* O : Biz)
		{
			const FVector2D H = FVector2D((SonVuran ? (SonVuran->Yer.X >= 0 ? 24 : -24) : 0) + n * 1.6, KaleY + 6 + n * 1.3); n++;
			const FVector2D D = H - O->Yer; O->Kosu(bG && D.Size() > 1 ? D.GetSafeNormal() * 5.4 : FVector2D::ZeroVector, 9, dt);
		}
		return;
	}
	if (!Sahip && !bPasBekler && VurusT > .35)      // boştaki topa en yakın arkadaşa geç
	{
		AKmOyuncu* En = Ben; double U = FVector2D::Distance(Ben->Yer, Yatay(Top.P)) - 1.5;
		for (AKmOyuncu* O : Biz) { const double D = FVector2D::Distance(O->Yer, Yatay(Top.P)); if (D < U) { U = D; En = O; } } Ben = En;
	}
	// yönetilen oyuncu
	const FVector2D Y = DunyaYon(G.Yon); double Hz = G.bDepar ? 7.7 : 5.4; if (Sahip == Ben) Hz *= .94; if (Guc > 0) Hz *= .72; if (Ben->Bekle > 0) Hz *= .5;
	FVector2D H = Y * Hz;
	if (Sahip != Ben && G.Yon.Size() < .2) { const FVector2D D = Yatay(Top.P) + Yatay(Top.V) * .35 - Ben->Yer; H = D.Size() > .3 ? D.GetSafeNormal() * 6.6 : FVector2D::ZeroVector; }      // girdi yoksa topa koş
	if (Ben->Durum == EKmDurum::Kos) Ben->Kosu(H, 17, dt); else Ben->Kosu(Ben->Hiz * .9, 8, dt);
	Ben->Yer.X = FMath::Clamp(Ben->Yer.X, -YanX, YanX); Ben->Yer.Y = FMath::Clamp(Ben->Yer.Y, KaleY + .4, 5.0);
	// takım arkadaşları: açığa koşu, savunma çizgisiyle birlikte
	int32 n = 0; for (AKmOyuncu* O : Biz) if (O != Ben)
	{
		const double S = n++ ? 1 : -1, BX = Ben->Yer.X; double HX = BX + S * 11; if (FMath::Abs(HX) > 27) HX = BX - S * 19;
		const FVector2D D = FVector2D(HX, FMath::Max(KaleY + 8, Ben->Yer.Y - 3.5)) - O->Yer;
		O->Kosu(D.Size() > .8 ? D.GetSafeNormal() * FMath::Min(6.4, D.Size() * 1.6) : FVector2D::ZeroVector, 9, dt); if (D.Size() <= .8) O->Bak(Yatay(Top.P) - O->Yer, 5, dt);
	}
	// şut ve pas
	if (!G.bSut) bSutBasili = false; if (!G.bPas) bPasBasili = false;
	if (Sahip == Ben && !bSutBekler && !bPasBekler)
	{
		if (G.bSut && !bSutBasili) Guc = FMath::Min(1.0, Guc + dt / .85);
		if (Guc > 0)
		{
			const FVector2D E = Y; double X = E.Size() > .3 ? FMath::Clamp(E.X * 1.25, -1.0, 1.0) * 3.25 : (Kaleci->Yer.X > Ben->Yer.X * .05 ? -2.4 : 2.4);
			Nisan = FVector2D(FMath::Lerp(Nisan.X, X, FMath::Min(1.0, dt * 12)), .35 + 2.05 * FMath::Pow(Guc, 1.4));
			if (!G.bSut || Guc >= 1) { bSutBekler = true; bSutBasili = true; Ben->Gec(EKmDurum::Vur); }
		}
		else if (G.bPas && !bPasBasili) { bPasBekler = true; bPasBasili = true; Ben->Gec(EKmDurum::Pas); }
	}
	if (Sahip == Ben && Ben->DurumT > .10) { if (bSutBekler) Sut(); else if (bPasBekler) PasVer(); }
}

void AKmOyun::Sut()
{
	const FVector2D P = Yatay(Top.P); const double U = FVector2D::Distance(P, KaleOrta); double Baski = 9; for (AKmOyuncu* O : Onlar) Baski = FMath::Min(Baski, FVector2D::Distance(O->Yer, Ben->Yer));
	const double Sapma = .16 + U * .016 + (Baski < 2 ? .22 : 0) + (Ben->Hiz.Size() > 6 ? .14 : 0) + FMath::Max(0.0, Guc - .8) * 1.6;
	auto Gauss = [&]() { return (Rast.FRand() + Rast.FRand() + Rast.FRand() - 1.5) * 1.15; };
	Hedef = FVector(Nisan.X + Gauss() * Sapma, KaleY, FMath::Max(TopR, Nisan.Y + Gauss() * Sapma * .8)); VurusHiz = 15.5 + 14.5 * Guc;
	Top.V = VurusHizi(Top.P, Hedef, VurusHiz); Top.Direk = 0; OnceDirek = 0; Sahip = nullptr; SonVuran = Ben; VurusT = 0; Guc = 0; bSutBekler = false; bSutYolda = true; bKaleciKarar = bKaleciBitti = false; Tepki = Rast.FRandRange(.17, .27);
	Ben->Bak(Yatay(Hedef) - P, 99, 1); Cal(TEXT("vurus_gercek"), 1);
}

void AKmOyun::PasVer()
{
	AKmOyuncu* H = PasHedefi(); bPasBekler = false; if (!H) return;
	const double U = FVector2D::Distance(H->Yer, Ben->Yer), Hz = FMath::Clamp(9.0 + U * .42, 10.5, 19.0); const FVector2D Yer = H->Yer + H->Hiz * (U / Hz) * .9 + FVector2D(0, -1.0);
	const FVector2D D = (Yer - Yatay(Top.P)).GetSafeNormal(); Top.V = FVector(D.X * Hz, D.Y * Hz, .6); Sahip = nullptr; SonVuran = Ben; VurusT = 0; bSutYolda = false; Ben->Bak(D, 99, 1); Ben = H; Cal(TEXT("vurus_gercek2"), .6f);
}

void AKmOyun::Savunma(double dt)
{
	const bool bCanli = Asama == EKmAsama::Oyun; const FVector2D T = Yatay(Top.P);
	AKmOyuncu* Baski = nullptr; double En = 1e9; for (AKmOyuncu* O : Onlar) { const double D = FVector2D::Distance(O->Yer, T) + (O->Bekle > 0 ? 4 : 0); if (D < En) { En = D; Baski = O; } }
	int32 n = 0;
	for (AKmOyuncu* O : Onlar)
	{
		if (O->Durum == EKmDurum::Kay) { O->Kosu(O->DurumT < .5 ? O->Yon * 5.5 : FVector2D::ZeroVector, 14, dt); }
		else if (!bCanli) { O->Kosu(FVector2D::ZeroVector, 7, dt); continue; }
		else
		{
			FVector2D H; double Hz = 6.3; const FVector2D KY = (KaleOrta - T).GetSafeNormal();
			if (O == Baski) { H = Sahip ? T + Sahip->Hiz * .22 + KY * .35 : T + Yatay(Top.V) * .3; Hz = 6.75; }
			else if (n == 0) { H = T + KY * 6 + FVector2D(O->Yer.X > T.X ? 1.5 : -1.5, 0); n++; }
			else { AKmOyuncu* M = nullptr; double U = 1e9; for (AKmOyuncu* B : Biz) if (B != Ben) { const double D = FVector2D::Distance(B->Yer, O->Yer); if (D < U) { U = D; M = B; } } H = M ? FMath::Lerp(M->Yer, KaleOrta, .30) : KaleOrta; }
			H.Y = FMath::Max(H.Y, KaleY + 5); if (O->Bekle > 0) Hz *= .35;
			const FVector2D D = H - O->Yer; O->Kosu(D.GetSafeNormal() * FMath::Min(Hz, D.Size() * 3.5), 10.5, dt); if (O->Hiz.Size() < 1) O->Bak(T - O->Yer, 6, dt);
		}
		if (!bCanli) continue;
		const double D = FVector2D::Distance(O->Yer, T);
		O->Temas = Sahip && D < 1.15 ? O->Temas + dt : 0;
		if (Sahip && !bSutBekler && O->Temas > .32 && O->Bekle <= 0 && O->Durum == EKmDurum::Kos && D < 1.05)
		{
			const bool bKay = Rast.FRand() < .35; const double Sans = (G.bDepar ? .30 : .20) + (Guc > .5 ? .1 : 0);
			if (Rast.FRand() < Sans)
			{
				if (bKay) O->Gec(EKmDurum::Kay);
				Sahip = nullptr; SonVuran = O; const FVector2D Y = (O->Yon + FVector2D(Rast.FRandRange(-.7, .7), .6)).GetSafeNormal(); Top.V = FVector(Y.X * 7, Y.Y * 7, 1.2); VurusT = 0; Cal(TEXT("vurus_gercek3"), .6f);
				AtakBit(0, TEXT("TOPU KAPTIRDIN"), FString::Printf(TEXT("%s araya girdi"), *O->Isim)); return;
			}
			if (bKay) O->Gec(EKmDurum::Kay); O->Bekle = bKay ? 1.8 : 1.0;
		}
		else if (!Sahip && VurusT > .06 && D < (bSutYolda ? .55 : .48) && Top.P.Z < 1.75 && (!SonVuran || SonVuran->Takim == 0 || VurusT > .45))      // araya girme / blok
		{
			if (Top.V.Size() > 13) { Top.V = FVector(Top.V.X * .25 + Rast.FRandRange(-4, 4), -Top.V.Y * .22, FMath::Abs(Top.V.Z) * .4 + 1.5); SonVuran = O; VurusT = 0; bSutYolda = false; Cal(TEXT("vurus_gercek3"), .5f); }
			else { Top.V *= .1; SonVuran = O; AtakBit(0, TEXT("ARAYA GİRDİLER"), FString::Printf(TEXT("%s topu aldı"), *O->Isim)); return; }
		}
	}
}

void AKmOyun::KaleciAdim(double dt)
{
	AKmOyuncu* K = Kaleci; const FVector2D T = Yatay(Top.P); const double U = FVector2D::Distance(T, KaleOrta);
	if (K->Durum == EKmDurum::Plonjon || K->Durum == EKmDurum::Elde) return;
	if (K->Durum == EKmDurum::Tut) { if (K->DurumT > .75) K->Gec(EKmDurum::Kos); return; }
	if (bSutYolda && !bKaleciKarar)
	{
		K->Kosu(K->Hiz * .5, 20, dt); K->Bak(T - K->Yer, 6, dt);
		if (VurusT < Tepki) return;
		bKaleciKarar = true; FVector Y; double S;
		if (!Kestir(Top, K->Yer.Y, Y, S) || FMath::Abs(Y.X) > KaleX + .9 || Y.Z > KaleH + .5) { bKurtarir = false; return; }
		const double D = Y.X - K->Yer.X, A = FMath::Abs(D), Yeter = .75 + FMath::Min(S, .62) * 4.3; SutYer = Y; SutSure = S;
		const double Yuk = Y.Z > 1.9 ? .55 : (Y.Z < .5 ? .15 : 0);
		bKurtarir = A < Yeter - Yuk && Rast.FRand() < .93;
		K->Yon = FVector2D(0, 1); K->Hiz = FVector2D::ZeroVector;
		if (A < .8 && Y.Z < 2.1) { K->Gec(EKmDurum::Tut); K->Yer.X += FMath::Clamp(D, -.45, .45) * .6; return; }
		K->PlonjonIlkX = K->Yer.X; K->PlonjonYan = D > 0 ? 1 : -1; K->PlonjonVaris = FMath::Clamp(S, .2, .7);
		K->PlonjonSonX = K->Yer.X + FMath::Sign(D) * FMath::Max(.2, FMath::Min(A, Yeter) - .85); K->Gec(EKmDurum::Plonjon); return;
	}
	if (bSutYolda && VurusT < 1.6) return;
	// yer tutma: topla kale ortası arasında, top yaklaşınca biraz öne
	const double On = FMath::GetMappedRangeValueClamped(FVector2D(34, 10), FVector2D(.9, 3.0), U); const FVector2D D = (T - KaleOrta).GetSafeNormal(); FVector2D H = KaleOrta + D * On; H.X = FMath::Clamp(H.X, -3.0, 3.0); H.Y = FMath::Max(H.Y, KaleY + .5);
	const bool bBos = !Sahip && U < 9 && Top.P.Z < 1.5 && VurusT > .5 && Asama == EKmAsama::Oyun; if (bBos) H = T;
	const FVector2D F = H - K->Yer; K->Kosu(F.GetSafeNormal() * FMath::Min(bBos ? 6.0 : 3.6, F.Size() * 5), 14, dt); if (!bBos) K->Bak(T - K->Yer, 9, dt);
}

void AKmOyun::TopAdim(double dt)
{
	if (Sahip)      // ayakta sürülen top: adımla açılıp kapanır
	{
		const double V = Sahip->Hiz.Size(); const FVector2D H = Sahip->Yer + Sahip->Yon * (.52 + (V > 6 ? .34 : .16) * (.5 + .5 * FMath::Sin(AtakT * 9)) * FMath::Min(1.0, V / 3));
		const FVector E(H.X, H.Y, TopR), O = Top.P; Top.P = FMath::Lerp(Top.P, E, FMath::Min(1.0, dt * 26)); Top.V = (Top.P - O) / FMath::Max(dt, 1e-5); return;
	}
	if (Kaleci->Durum == EKmDurum::Elde) { const FVector2D H = Kaleci->Yer + Kaleci->Yon * .36; Top.P = FVector(H.X, H.Y, 1.14); Top.V = FVector::ZeroVector; return; }
	const FVector O = Top.P; Top.Adim(dt);
	if (Top.Direk > OnceDirek) { OnceDirek = Top.Direk; Cal(TEXT("direk1"), .9f); Coskun = FMath::Max(Coskun, .35); }
	if (Asama != EKmAsama::Oyun) return;
	// kaleci
	const FVector2D T = Yatay(Top.P); const double KD = FVector2D::Distance(T, Kaleci->Yer);
	if (bSutYolda && bKaleciKarar && bKurtarir && !bKaleciBitti && (O.Y - Kaleci->Yer.Y - .12) * (Top.P.Y - Kaleci->Yer.Y - .12) <= 0 && O.Y > Top.P.Y)
	{
		bKaleciBitti = true; const double A = FMath::Abs(Top.P.X - Kaleci->PlonjonIlkX), Hz = Top.V.Size(); Cal(TEXT("vurus_gercek3"), .7f);
		if (Kaleci->Durum == EKmDurum::Tut && Hz < 25) { Kaleci->Gec(EKmDurum::Elde); AtakBit(2, TEXT("KALECİ TUTTU"), TEXT("Köşeleri dene")); return; }
		// çelme: yana ve öne seker, dönen top oynanır
		const double Yn = Kaleci->Durum == EKmDurum::Plonjon ? Kaleci->PlonjonYan : (Rast.FRand() < .5 ? -1 : 1);
		Top.V = FVector(Yn * Rast.FRandRange(3.0, 8.0), Hz * Rast.FRandRange(.10, .32), Rast.FRandRange(.5, 3.2)); if (A > 2.6 && Rast.FRand() < .6) Top.V = FVector(Yn * Rast.FRandRange(7, 11), -Hz * .3, 2.5);
		SonVuran = Kaleci; VurusT = 0; bSutYolda = false; Coskun = .4; Cal(TEXT("ooo"), .8f); return;
	}
	if (!bSutYolda && VurusT > .3 && KD < .8 && Top.P.Z < 1.9 && Top.V.Size() < 14 && Kaleci->Durum != EKmDurum::Plonjon) { Kaleci->Gec(EKmDurum::Elde); AtakBit(2, TEXT("KALECİDE"), SonVuran && SonVuran->Takim == 0 ? TEXT("Top kaleciye gitti") : TEXT("Dönen topu kaleci aldı")); return; }
	if (Top.bKalede) { const double U = SonVuran ? FVector2D::Distance(SonVuran->Yer, KaleOrta) : 0; AtakBit(1, TEXT("GOOOL!"), SonVuran && SonVuran->Takim == 0 ? FString::Printf(TEXT("%s  ·  %.0f metre  ·  %.0f km/sa"), *SonVuran->Isim, U, VurusHiz * 3.6) : TEXT("Kendi kalesine!")); return; }
	if (Top.P.Y < KaleY - TopR) { const bool bKurt = SonVuran == Kaleci; AtakBit(bKurt ? 2 : 3, bKurt ? TEXT("KALECİ KURTARDI") : (OnceDirek ? TEXT("DİREK!") : TEXT("AUT")), bKurt ? TEXT("Kornere çeldi") : (Top.P.Z > KaleH ? TEXT("Üstten, gücü biraz azalt") : TEXT("Az farkla dışarı"))); return; }
	if (FMath::Abs(Top.P.X) > YanX + TopR) { AtakBit(SonVuran == Kaleci ? 2 : 3, TEXT("TOP DIŞARIDA"), TEXT("")); return; }
	if (Top.P.Y > 6) { AtakBit(0, TEXT("ATAK BİTTİ"), TEXT("Top uzaklaştı")); return; }
	// boş topu bizden biri alır
	if (Top.P.Z < 1.1) for (AKmOyuncu* B : Biz) if ((B != SonVuran || VurusT > .5) && FVector2D::Distance(B->Yer, T) < (Top.V.Size() > 16 ? .5 : .85) && B->Durum == EKmDurum::Kos)
	{ Sahip = Ben = B; bSutYolda = false; Top.bKalede = false; Guc = 0; bSutBasili = G.bSut; bPasBasili = G.bPas; return; }
}

void AKmOyun::TopCiz(double dt)
{
	if (!TopAktor) return;
	if (!bTekrarda) { const FVector2D V = Yatay(Top.V); const double H = V.Size(); if (H > .05) TopDon = FQuat(FVector(-V.Y / H, V.X / H, 0), FMath::Min(H, 14.0) * dt / TopR) * TopDon; TopDon.Normalize(); TopAktor->SetActorLocationAndRotation(Top.P * 100, TopDon); }
}

// ---------- tekrar ----------
void AKmOyun::Kaydet(double dt)
{
	IzT += dt; if (IzT < 1.0 / 60) return; IzT = FMath::Min(IzT - 1.0 / 60, 1.0 / 60);
	FAnKare A; A.K.SetNum(Hepsi.Num()); for (int32 i = 0; i < Hepsi.Num(); i++) Hepsi[i]->AnAl(A.K[i]); A.T = Top.P; A.D = TopDon; Iz.Add(MoveTemp(A));
}
void AKmOyun::TekrarAdim(double dt)
{
	TekrarT += dt * 60 * .45; const int32 A = FMath::Clamp((int32)TekrarT, 0, Iz.Num() - 2); const double t = FMath::Clamp(TekrarT - A, 0.0, 1.0);
	for (int32 i = 0; i < Hepsi.Num(); i++) Hepsi[i]->AnKoy(Iz[A].K[i], Iz[A + 1].K[i], t);
	Top.P = FMath::Lerp(Iz[A].T, Iz[A + 1].T, t); TopAktor->SetActorLocationAndRotation(Top.P * 100, FQuat::Slerp(Iz[A].D, Iz[A + 1].D, t));
}

// ---------- kamera ----------
void AKmOyun::Kamera(double dt)
{
	APlayerController* PC = GetWorld()->GetFirstPlayerController(); AKmPawn* P = PC ? Cast<AKmPawn>(PC->GetPawn()) : nullptr; if (!Ben) return;
	FVector Y, B; double F = 60, Yum = 5; const FVector T = Top.P;
	if (Asama == EKmAsama::Karsilama) { const double A = AsamaT * .06; Y = FVector(30 * FMath::Sin(A + .6), KaleY + 34 + 10 * FMath::Cos(A), 11); B = FVector(0, KaleY + 8, 2); }
	else if (bTekrarda) { const double S = Iz.Num() && Iz[FMath::Min(GolIz, Iz.Num() - 1)].T.X > 0 ? -1 : 1; Y = FVector(S * 1.7, KaleY - 1.15, 1.6); B = FMath::Lerp(FVector(T.X, T.Y, FMath::Max(T.Z, 1.0)), FVector(0, KaleY + 8, 1.1), .35); F = 74; Yum = 12; }
	else if (bYayin) { Y = FVector(37, FMath::Clamp(T.Y, -48.0, 0.0) + 2, 14); B = FVector(T.X * .55, T.Y - 3, .5); F = 42; }
	else
	{
		const FVector2D K = Sahip ? Sahip->Yer : FMath::Lerp(Ben->Yer, Yatay(T), .35), On = ((KaleOrta - K).GetSafeNormal() * .75 + FVector2D(0, -1) * .45).GetSafeNormal();
		const FVector2D A = K - On * 7.6; Y = FVector(A.X, A.Y, 3.1); const FVector2D C = K + On * 8.5; B = FVector(C.X, C.Y, .9); F = Guc > 0 ? 54 : 61;
		if (Asama == EKmAsama::Sonuc && Sonuclar.Last() == 1) { const FVector2D S = (SonVuran ? SonVuran->Yer : K); Y = FVector(S.X * .72, S.Y + 8.5, 3.6); B = FVector(S.X, S.Y, 1.0); F = 46; Yum = 2.5; }
	}
	if (bKamIlk) { KamYer = Y; KamBak = B; KamFov = F; bKamIlk = false; if (PC && PC->PlayerCameraManager) PC->PlayerCameraManager->SetGameCameraCutThisFrame(); }
	const double k = 1 - FMath::Exp(-dt * Yum); KamYer = FMath::Lerp(KamYer, Y, k); KamBak = FMath::Lerp(KamBak, B, FMath::Min(1.0, k * 1.6)); KamFov = FMath::Lerp(KamFov, F, k);
	if (P) { P->SetActorLocationAndRotation(KamYer * 100, (KamBak - KamYer).Rotation()); if (PC) PC->SetControlRotation((KamBak - KamYer).Rotation()); P->Kamera->SetFieldOfView(KamFov); }
}

// ---------- ekran ----------
void AKmHUD::Kutu(double X, double Y, double W, double H, FLinearColor R) { FCanvasTileItem T(FVector2D(X, Y), FVector2D(W, H), R); T.BlendMode = SE_BLEND_Translucent; Canvas->DrawItem(T); }
void AKmHUD::Yazi(const FString& M, double X, double Y, int32 Boy, FLinearColor R, double Hiza, bool bKalin)
{
	const double O = Canvas->SizeY / 1080.0; if (!Font) Font = LoadObject<UFont>(nullptr, TEXT("/Engine/EngineFonts/Roboto.Roboto"));
	const FSlateFontInfo F(Font.Get(), FMath::Max(8, FMath::RoundToInt(Boy * O * .75)), bKalin ? FName(TEXT("Bold")) : FName(TEXT("Regular")));
	FCanvasTextItem T(FVector2D(X, Y), FText::FromString(M), F, R); T.EnableShadow(FLinearColor(0, 0, 0, .7f)); T.bCentreX = Hiza == .5; T.BlendMode = SE_BLEND_Translucent;
	Canvas->DrawItem(T);
}
void AKmHUD::DrawHUD()
{
	Super::DrawHUD(); const AKmOyun* O = GetWorld()->GetAuthGameMode<AKmOyun>(); if (!O || !Canvas) return;
	const double W = Canvas->SizeX, H = Canvas->SizeY, S = H / 1080.0; const FLinearColor Sari(1, .74f, .05f), Beyaz(1, 1, 1), Soluk(1, 1, 1, .72f), Koyu(0, 0, 0, .55f);
	if (O->Asama == EKmAsama::Karsilama)
	{
		Kutu(0, H * .16, W, H * .66, Koyu); Yazi(TEXT("KAPTAN MECİT"), W / 2, H * .20, 84, Sari, .5); Yazi(TEXT("ŞUT SERİSİ  ·  Unreal denemesi"), W / 2, H * .30, 34, Beyaz, .5);
		const TCHAR* L[] = { TEXT("Koş:  W A S D  ya da yön tuşları        Depar:  Shift"), TEXT("Şut:  Boşluk (basılı tut, bırak; yönle köşe seç)        Pas:  E"), TEXT("Kamera:  C        Görüntü kalitesi:  G        Baştan:  R        Çıkış:  Esc"), TEXT("Oyun kolu:  sol çubuk koş, RT depar, B şut, A pas, Y kamera") };
		for (int32 i = 0; i < 4; i++) Yazi(L[i], W / 2, H * (.41 + i * .055), 28, Beyaz, .5, false);
		Yazi(TEXT("10 atağın var. Kaç gol atarsın?"), W / 2, H * .655, 32, Beyaz, .5);
		if (FMath::Fmod(O->AsamaT, 1.2) < .85) Yazi(TEXT("Başlamak için BOŞLUK"), W / 2, H * .725, 36, Sari, .5);
		Yazi(TEXT("Bir Mr. Anduv! yapımı  ·  Tribün sesi: Gregor Quendel (CC BY 4.0)"), W / 2, H * .955, 18, Soluk, .5, false); return;
	}
	// üst şerit
	Kutu(40 * S, 36 * S, 372 * S, 74 * S, Koyu); Yazi(FString::Printf(TEXT("GOL  %d"), O->Gol), 62 * S, 50 * S, 38, Sari);
	Yazi(FString::Printf(TEXT("ATAK  %d / %d"), FMath::Min(O->Atak + (O->Asama == EKmAsama::Oyun || O->Asama == EKmAsama::Hazir ? 1 : 0), AKmOyun::AtakSayisi), AKmOyun::AtakSayisi), 202 * S, 54 * S, 30, Beyaz);
	for (int32 i = 0; i < AKmOyun::AtakSayisi; i++) { const bool b = O->Sonuclar.IsValidIndex(i); Kutu((40 + i * 37.4) * S, 116 * S, 33 * S, 10 * S, !b ? FLinearColor(1, 1, 1, .2f) : (O->Sonuclar[i] == 1 ? FLinearColor(.1f, .85f, .25f) : FLinearColor(.85f, .12f, .1f))); }
	if (O->Asama == EKmAsama::Oyun)
	{
		const double K = FMath::Max(0.0, AKmOyun::Sure - O->AtakT); Yazi(FString::Printf(TEXT("%.0f"), FMath::CeilToDouble(K)), W / 2, 40 * S, 44, K < 6 ? FLinearColor(1, .2f, .1f) : Beyaz, .5);
		if (O->Ben)
		{
			const FVector P = Project(O->Ben->GetActorLocation() + FVector(0, 0, 222)); if (P.Z > 0) { for (int32 i = 0; i < 9; i++) Kutu(P.X - (9 - i) * 1.5 * S, P.Y + (i * 1.7 - 18) * S, (9 - i) * 3 * S, 2.2 * S, Sari); if (O->AtakT < 2.5) Yazi(O->Ben->Isim, P.X, P.Y - 56 * S, 22, Beyaz, .5); }
			if (O->Guc > 0)
			{
				const double G = 300 * S, X = W / 2 - G / 2, Y = H - 130 * S; Kutu(X - 5 * S, Y - 5 * S, G + 10 * S, 30 * S, Koyu); Kutu(X, Y, G * O->Guc, 20 * S, O->Guc > .82 ? FLinearColor(.95f, .15f, .08f) : FLinearColor(.2f + O->Guc, .85f, .15f)); Yazi(TEXT("ŞUT GÜCÜ"), W / 2, Y - 38 * S, 20, Beyaz, .5);
				const FVector N = Project(FVector(O->Nisan.X, Km::KaleY, O->Nisan.Y) * 100); if (N.Z > 0) { const double R = 15 * S, K2 = 4 * S; Kutu(N.X - R, N.Y - K2 / 2, R * .6, K2, Sari); Kutu(N.X + R * .4, N.Y - K2 / 2, R * .6, K2, Sari); Kutu(N.X - K2 / 2, N.Y - R, K2, R * .6, Sari); Kutu(N.X - K2 / 2, N.Y + R * .4, K2, R * .6, Sari); }
			}
		}
	}
	if (O->Asama == EKmAsama::Hazir) Yazi(O->Mesaj, W / 2, H * .30, 72, Beyaz, .5);
	if (O->Asama == EKmAsama::Sonuc) { const bool b = O->Sonuclar.Last() == 1; Yazi(O->Mesaj, W / 2, H * .16, b ? 130 : 72, b ? Sari : Beyaz, .5); Yazi(O->AltMesaj, W / 2, H * (b ? .30 : .245), 32, Beyaz, .5); }
	if (O->Asama == EKmAsama::Tekrar) { Kutu(W - 262 * S, 36 * S, 222 * S, 60 * S, Koyu); Yazi(TEXT("TEKRAR"), W - 151 * S, 46 * S, 34, Sari, .5); Yazi(TEXT("Geçmek için BOŞLUK"), W / 2, H * .93, 24, Soluk, .5, false); }
	if (O->Asama == EKmAsama::Bitti)
	{
		Kutu(0, H * .22, W, H * .52, Koyu); Yazi(TEXT("SERİ BİTTİ"), W / 2, H * .26, 60, Beyaz, .5); Yazi(FString::Printf(TEXT("%d GOL"), O->Gol), W / 2, H * .35, 120, Sari, .5);
		Yazi(O->Gol >= 7 ? TEXT("Kaptan gibi oynadın!") : (O->Gol >= 4 ? TEXT("İyi iş, golcü.") : TEXT("Kaleci bugün formundaydı.")), W / 2, H * .53, 36, Beyaz, .5); Yazi(TEXT("Yeniden oynamak için BOŞLUK"), W / 2, H * .63, 32, Sari, .5);
	}
}

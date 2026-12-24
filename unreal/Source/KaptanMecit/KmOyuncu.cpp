#include "KmOyuncu.h"
#include "Components/PoseableMeshComponent.h"
#include "Engine/SkinnedAsset.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Dom/JsonObject.h"
#include "Serialization/JsonReader.h"
#include "Serialization/JsonSerializer.h"

static TMap<FString, FKmKlip> GKlip;
static TArray<FName> GKemik;

const FKmKlip* AKmOyuncu::Klip(const TCHAR* Ad) { return GKlip.Find(Ad); }

bool AKmOyuncu::KlipleriYukle()
{
	if (GKlip.Num()) return true;
	FString M; TSharedPtr<FJsonObject> J;
	if (!FFileHelper::LoadFileToString(M, *(FPaths::ProjectContentDir() / TEXT("KM/Veri/hareket.json")))) return false;
	if (!FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(M), J) || !J) return false;
	for (const auto& K : J->GetArrayField(TEXT("kemikler"))) GKemik.Add(FName(*K->AsString()));
	for (const auto& It : J->GetObjectField(TEXT("klipler"))->Values)
	{
		const TSharedPtr<FJsonObject> O = It.Value->AsObject(); FKmKlip K;
		for (const auto& F : O->GetArrayField(TEXT("kare")))
		{
			TArray<FQuat> Q;
			for (const auto& V : F->AsArray()) { const auto& A = V->AsArray(); FQuat q(-A[0]->AsNumber(), -A[2]->AsNumber(), -A[1]->AsNumber(), A[3]->AsNumber()); q.Normalize(); Q.Add(q); }   // Godot → Unreal ekseni
			K.Kare.Add(MoveTemp(Q));
		}
		auto Dizi = [&](const TCHAR* Ad, TArray<float>& H) { const TArray<TSharedPtr<FJsonValue>>* D; if (O->TryGetArrayField(Ad, D)) for (const auto& V : *D) H.Add(V->AsNumber()); };
		Dizi(TEXT("kok_y"), K.KokY); Dizi(TEXT("yan"), K.Yan);
		auto Sayi = [&](const TCHAR* Ad, float& H) { double D; if (O->TryGetNumberField(Ad, D)) H = D; };
		Sayi(TEXT("sure"), K.Sure); Sayi(TEXT("fps"), K.Fps); Sayi(TEXT("hiz"), K.Hiz); Sayi(TEXT("adim_boyu"), K.Adim); Sayi(TEXT("temas"), K.Temas);
		GKlip.Add(FString(*It.Key), MoveTemp(K));
	}
	return GKlip.Num() > 0;
}

void FKmKlip::Ornek(double E, bool bDongu, TArray<FQuat>& Q, double& Y) const
{
	const int32 N = Kare.Num(); const double X = bDongu ? FMath::Frac(E) * N : FMath::Clamp(E, 0.0, 1.0) * (N - 1);
	const int32 A = FMath::Min((int32)X, N - 1), B = bDongu ? (A + 1) % N : FMath::Min(A + 1, N - 1); const double T = X - A;
	Q.SetNum(Kare[A].Num());
	for (int32 i = 0; i < Q.Num(); i++) Q[i] = FQuat::Slerp(Kare[A][i], Kare[B][i], T);
	Y = KokY.Num() == N ? FMath::Lerp((double)KokY[A], (double)KokY[B], T) : 0;
}
double FKmKlip::YanAl(double E) const
{
	if (!Yan.Num()) return E;
	const double X = FMath::Clamp(E, 0.0, 1.0) * (Yan.Num() - 1); const int32 A = (int32)X;
	return FMath::Lerp((double)Yan[A], (double)Yan[FMath::Min(A + 1, Yan.Num() - 1)], X - A);
}

AKmOyuncu::AKmOyuncu()
{
	PrimaryActorTick.bCanEverTick = false;
	Govde = CreateDefaultSubobject<UPoseableMeshComponent>(TEXT("Govde")); SetRootComponent(Govde);
	Govde->SetMobility(EComponentMobility::Movable); Govde->BoundsScale = 1.6f;
}

void AKmOyuncu::Koy(FVector2D P, FVector2D Y)
{
	Yer = P; Hiz = FVector2D::ZeroVector; Yon = Y.GetSafeNormal(); Gec(EKmDurum::Kos); Bekle = 0; bIlk = true; Egim = 0;
}

void AKmOyuncu::Kosu(FVector2D H, double Ivme, double dt)
{
	const FVector2D D = H - Hiz; const double L = D.Size();
	Hiz += L > Ivme * dt ? D / L * Ivme * dt : D;
	Yer += Hiz * dt;
	if (Hiz.Size() > .4) Bak(Hiz, 9.0, dt);
}

void AKmOyuncu::Bak(FVector2D Y, double Hizi, double dt)
{
	if (Y.SizeSquared() < 1e-6) return;
	const double A = FMath::Atan2(Yon.Y, Yon.X), B = FMath::Atan2(Y.Y, Y.X), D = FMath::FindDeltaAngleRadians(A, B);
	const double C = A + FMath::Clamp(D, -Hizi * dt, Hizi * dt); Yon = FVector2D(FMath::Cos(C), FMath::Sin(C));
}

void AKmOyuncu::Poz(double dt)
{
	if (!KlipleriYukle()) return;
	DurumT += dt; Saat += dt; Bekle = FMath::Max(0.0, Bekle - dt);
	TArray<FQuat> Q, R; double Y = 0, Y2 = 0, Yumusak = 16; const double V = Hiz.Size();
	auto KareyeGit = [&](const TCHAR* Ad, double F) { const FKmKlip* K = Klip(Ad); K->Ornek((F / (30.0 / K->Fps)) / (K->Kare.Num() - 1), false, Q, Y); return K; };
	switch (Durum)
	{
	case EKmDurum::Vur: case EKmDurum::Pas:
	{
		const FKmKlip* K = Klip(TEXT("vurus")); const double T = K->Temas;       // temas: DurumT = 0,10
		const double E = DurumT < .10 ? FMath::Lerp(T - .22, T, DurumT / .10) : FMath::Lerp(T, T + .36, (DurumT - .10) / .34);
		K->Ornek(E, false, Q, Y); Yumusak = 30; if (DurumT > .44) Gec(EKmDurum::Kos); break;
	}
	case EKmDurum::Kay: KareyeGit(TEXT("kayma"), FMath::Min(6 + DurumT * 30, 53.0)); Yumusak = 20; if (DurumT > 1.55) Gec(EKmDurum::Kos); break;
	case EKmDurum::Plonjon:
	{
		const double F = DurumT < PlonjonVaris ? FMath::Lerp(8.0, 30.0, DurumT / PlonjonVaris) : 30 + (DurumT - PlonjonVaris) * 34;
		KareyeGit(PlonjonYan > 0 ? TEXT("plonjon_sol") : TEXT("plonjon_sag"), FMath::Min(F, 90.0));
		Yer.X = FMath::Lerp(PlonjonIlkX, PlonjonSonX, FMath::SmoothStep(0.0, 1.0, FMath::Clamp(DurumT / (PlonjonVaris * 1.25), 0.0, 1.0)));
		Yumusak = 30; if (F > 90) Gec(EKmDurum::Kos); break;
	}
	case EKmDurum::Tut: { const FKmKlip* K = Klip(TEXT("tutma")); K->Ornek(FMath::Min(.95, .15 + DurumT * 1.1), false, Q, Y); Yumusak = 26; break; }
	case EKmDurum::Elde: { const FKmKlip* K = Klip(TEXT("gk_tutus")); K->Ornek(Saat / K->Sure, true, Q, Y); Y = 0; break; }
	case EKmDurum::Sevinc: if (V < .45) { const FKmKlip* K = Klip(No % 2 ? TEXT("sevinc2") : TEXT("sevinc")); K->Ornek(Saat / K->Sure + No * .13, true, Q, Y); Y = 0; break; }
	// koşarken sevinç: bacaklar koşudan, kollar sevinçten (aşağıda)
	default:
	{
		const FKmKlip *A = Klip(TEXT("yuru")), *B = Klip(TEXT("kos")), *D = Klip(TEXT("depar"));
		if (bKaleci && V < .8) { const FKmKlip* K = Klip(TEXT("gk_hazir")); K->Ornek(Saat / K->Sure, true, Q, Y); Y = 0; break; }
		const FKmKlip *K1 = V < B->Hiz ? A : B, *K2 = V < B->Hiz ? B : D;
		const double W = FMath::Clamp((V - K1->Hiz) / (K2->Hiz - K1->Hiz), 0.0, 1.0);
		double Ad = FMath::Lerp((double)K1->Adim, (double)K2->Adim, W); if (V > D->Hiz) Ad *= FMath::Lerp(1.0, 1.25, FMath::Clamp((V - D->Hiz) / 3.0, 0.0, 1.0));
		Evre = FMath::Frac(Evre + V * dt / Ad); K1->Ornek(Evre, true, Q, Y); K2->Ornek(Evre, true, R, Y2);
		for (int32 i = 0; i < Q.Num(); i++) Q[i] = FQuat::Slerp(Q[i], R[i], W);
		Y = FMath::Lerp(Y, Y2, W);
		if (V < .8)      // dururken: bacaklar düzleşir, hafif nefes
		{
			const double S = FMath::Clamp(1 - V / .8, 0.0, 1.0);
			for (int32 i = 1; i < Q.Num(); i++) Q[i] = FQuat::Slerp(Q[i], FQuat::Identity, S * (i >= 10 ? .82 : .45));
			Q[3] = Q[3] * FQuat(FVector(1, 0, 0), -.03 * FMath::Sin(Saat * 1.9) * S); Y = FMath::Lerp(Y, 0.0, S);
		}
		if (Durum == EKmDurum::Sevinc) { const FKmKlip* K = Klip(TEXT("sevinc")); K->Ornek(Saat / K->Sure, true, R, Y2); for (int32 i = 4; i < 10; i++) Q[i] = R[i]; }
		if (Durum == EKmDurum::Uzgun) Q[5] = FQuat(FVector(1, 0, 0), -.55);      // baş öne
	}
	}
	const double Yaw = FMath::Atan2(Yon.Y, Yon.X), Don = FMath::FindDeltaAngleRadians(SonYaw, Yaw) / FMath::Max(dt, 1e-3); SonYaw = Yaw;
	const bool bKosar = Durum == EKmDurum::Kos || Durum == EKmDurum::Sevinc;
	Egim = FMath::Lerp(Egim, bKosar ? FMath::Clamp(Don * V * .03, -.3, .3) : 0.0, FMath::Min(1.0, dt * 10));      // viraja yatış
	Q[0] = FQuat(FVector(0, 1, 0), Egim);
	if (bIlk || Son.Num() != Q.Num()) { Son = Q; SonKokY = Y; bIlk = false; }
	const double F = 1 - FMath::Exp(-dt * Yumusak);
	for (int32 i = 0; i < Q.Num(); i++) Son[i] = FQuat::Slerp(Son[i], Q[i], F);
	SonKokY = FMath::Lerp(SonKokY, Y, F);
	Bas(Son, SonKokY);
}

void AKmOyuncu::Bas(const TArray<FQuat>& Q, double KokY)
{
	SetActorLocationAndRotation(FVector(Yer.X * 100, Yer.Y * 100, 0), FRotator(0, FMath::RadiansToDegrees(FMath::Atan2(Yon.Y, Yon.X)) - 90, 0));
	const USkinnedAsset* M = Govde->GetSkinnedAsset(); if (!M) return;
	const FReferenceSkeleton& S = M->GetRefSkeleton();
	if (KemikNo.Num() != GKemik.Num())
	{
		KemikNo.Reset(); for (FName K : GKemik) KemikNo.Add(S.FindBoneIndex(K));
		if (Govde->BoneSpaceTransforms.Num() != S.GetNum()) { Govde->BoneSpaceTransforms = S.GetRefBonePose(); }
	}
	if (Govde->BoneSpaceTransforms.Num() != S.GetNum()) return;
	for (int32 i = 0; i < Q.Num(); i++) if (KemikNo.IsValidIndex(i) && KemikNo[i] >= 0)
	{
		FTransform T = S.GetRefBonePose()[KemikNo[i]]; T.SetRotation(Q[i]); if (i == 0) T.AddToTranslation(FVector(0, 0, KokY * 100));
		Govde->BoneSpaceTransforms[KemikNo[i]] = T;
	}
	Govde->MarkRefreshTransformDirty(); Govde->RefreshBoneTransforms();
}

void AKmOyuncu::AnAl(FKmAn& A) const { A.Yer = Yer; A.Yaw = FMath::Atan2(Yon.Y, Yon.X); A.KokY = SonKokY; A.Q = Son; }
void AKmOyuncu::AnKoy(const FKmAn& A, const FKmAn& B, double t)
{
	if (A.Q.Num() != B.Q.Num() || !A.Q.Num()) return;
	Yer = FMath::Lerp(A.Yer, B.Yer, t); const double Y = A.Yaw + FMath::FindDeltaAngleRadians(A.Yaw, B.Yaw) * t; Yon = FVector2D(FMath::Cos(Y), FMath::Sin(Y));
	TArray<FQuat> Q; Q.SetNum(A.Q.Num()); for (int32 i = 0; i < Q.Num(); i++) Q[i] = FQuat::Slerp(A.Q[i], B.Q[i], t);
	Bas(Q, FMath::Lerp(A.KokY, B.KokY, t));
}

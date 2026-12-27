// Top fiziği. Saha birimi metre: X yan (−34..34), Y boy (kale Y = −52,5), Z yükseklik. Sahne = saha × 100.
#pragma once
#include "CoreMinimal.h"

namespace Km
{
	constexpr double KaleY = -52.5, KaleX = 3.66, KaleH = 2.44, AgDerin = 2.0, YanX = 34.0, TopR = 0.12, DirekR = 0.06;

	struct FTop
	{
		FVector P = FVector(0, 0, TopR), V = FVector::ZeroVector;
		bool bKalede = false;     // çizgiyi direklerin arasından geçti
		int32 Direk = 0;          // bu vuruşta direğe çarpma sayısı

		void Adim(double dt);
	};

	// hedefe (kale düzleminde x, yükseklik) verilen hızla giden vuruşun ilk hızı; hava direnci ve yerçekimi sayılır
	FVector VurusHizi(const FVector& P, const FVector& Hedef, double Hiz);
	// top Y düzlemine varınca nerede ve ne zaman olur; varmazsa false
	bool Kestir(const FTop& T, double Y, FVector& Yer, double& Sure);
}

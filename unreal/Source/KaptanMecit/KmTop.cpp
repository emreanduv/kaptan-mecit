#include "KmTop.h"

namespace Km
{
	static bool Carp(FTop& T, const FVector& A, const FVector& B)      // direk / üst direk: kapsül
	{
		const FVector N = FMath::ClosestPointOnSegment(T.P, A, B);
		FVector D = T.P - N; const double L = D.Size(), R = TopR + DirekR;
		if (L >= R || L < 1e-6) return false;
		D /= L; T.P = N + D * R;
		const double Vn = T.V | D;
		if (Vn < 0) { T.V -= D * Vn * 1.62; T.Direk++; }
		return true;
	}

	void FTop::Adim(double dt)
	{
		const FVector Once = P;
		const double S = V.Size();
		V -= V * (0.0125 * S * dt);
		if (P.Z > TopR + 1e-3 || V.Z > 0.05) V.Z -= 9.81 * dt;
		P += V * dt;
		if (P.Z < TopR)
		{
			P.Z = TopR;
			if (V.Z < -0.7) { V.Z *= -0.58; V.X *= 0.86; V.Y *= 0.86; } else V.Z = 0;
		}
		if (P.Z <= TopR + 1e-3 && V.Z == 0)      // yuvarlanma
		{
			const double H = V.Size2D();
			const double Y = FMath::Max(0.0, H - 2.1 * dt);
			if (H > 1e-6) { V.X *= Y / H; V.Y *= Y / H; }
		}
		if (bKalede)     // ağ: üç yan ve tavan topu yumuşakça tutar
		{
			auto Ag = [&](double& X, double& Vx, double Sinir, double Yon) { if (X * Yon > Sinir * Yon) { X = Sinir; Vx *= -0.08; V *= 0.55; } };
			Ag(P.Y, V.Y, KaleY - AgDerin + 0.15, -1); Ag(P.X, V.X, KaleX - 0.05, 1); Ag(P.X, V.X, -KaleX + 0.05, -1); Ag(P.Z, V.Z, KaleH - 0.15, 1);
			if (P.Y > KaleY - 0.15) { P.Y = KaleY - 0.15; V.Y = FMath::Min(0.0, V.Y); }
			return;
		}
		for (double X : { -KaleX - DirekR, KaleX + DirekR }) Carp(*this, FVector(X, KaleY, 0), FVector(X, KaleY, KaleH + DirekR));
		Carp(*this, FVector(-KaleX, KaleY, KaleH + DirekR), FVector(KaleX, KaleY, KaleH + DirekR));
		if (Once.Y >= KaleY - TopR && P.Y < KaleY - TopR && FMath::Abs(P.X) < KaleX && P.Z < KaleH) bKalede = true;
	}

	bool Kestir(const FTop& T, double Y, FVector& Yer, double& Sure)
	{
		FTop K = T; const double dt = 1.0 / 120;
		for (int32 i = 0; i < 360; i++)
		{
			const FVector O = K.P; K.Adim(dt);
			if ((O.Y - Y) * (K.P.Y - Y) <= 0 && O.Y != K.P.Y)
			{
				const double A = (O.Y - Y) / (O.Y - K.P.Y); Yer = FMath::Lerp(O, K.P, A); Sure = (i + A) * dt; return true;
			}
		}
		return false;
	}

	FVector VurusHizi(const FVector& P, const FVector& Hedef, double Hiz)
	{
		FVector Nisan = Hedef;
		FVector V = FVector::ZeroVector;
		for (int32 i = 0; i < 8; i++)      // ıskayı ölç, nişanı düzelt
		{
			const FVector D(Nisan.X - P.X, Nisan.Y - P.Y, 0); const double L = FMath::Max(0.5, D.Size()), t = L / Hiz;
			V = D / L * Hiz; V.Z = (Nisan.Z - P.Z) / t + 0.5 * 9.81 * t;
			FTop K; K.P = P; K.V = V; const double dt = 1.0 / 240; const FVector Yon = D / L; const double Uz = (Hedef - P) | Yon;
			for (int32 j = 0; j < 900; j++)
			{
				const double S = K.V.Size(); K.V -= K.V * (0.0125 * S * dt); K.V.Z -= 9.81 * dt; K.P += K.V * dt;
				if (((K.P - P) | Yon) >= Uz) break;
			}
			Nisan.X += (Hedef.X - K.P.X) * 0.8; Nisan.Z += (Hedef.Z - K.P.Z) * 0.8;
		}
		return V;
	}
}

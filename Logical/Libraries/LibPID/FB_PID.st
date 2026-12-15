(*
  FB_PID - Controlador PID discreto (forma ISA / ideal)

      u(t) = Kp * [ e(t) + 1/Ti * integral(e) dt + Td * d(-PV)/dt ]

  - Acao derivativa calculada sobre a medicao (evita "chute" na mudanca de set point)
    e filtrada por um filtro de 1a ordem com constante Td/N.
  - Integral por Euler (retangular para tras).
  - Anti-windup por integracao condicional: o integrador nao avanca quando a saida
    esta saturada e o erro empurra para alem do limite.
  - Hold: saida em OutMin mantendo o integrador congelado (pausa por intertravamento).
*)
FUNCTION_BLOCK FB_PID
	(* ----- Desabilitado: zera tudo ----- *)
	IF NOT Enable THEN
		Out := OutMin;
		Error := SP - PV;
		P := 0.0;
		I := 0.0;
		D := 0.0;
		Saturated := FALSE;
		pvPrev := PV;
		initDone := TRUE;
		RETURN;
	END_IF

	IF NOT initDone THEN
		pvPrev := PV;
		initDone := TRUE;
	END_IF

	Error := SP - PV;

	(* ----- Proporcional ----- *)
	P := Kp * Error;

	(* ----- Derivativa na medicao com filtro ----- *)
	IF (Td > 0.0) AND (Ts > 0.0) THEN
		IF N > 0.0 THEN
			D := (Td / N) / ((Td / N) + Ts) * D - (Kp * Td / ((Td / N) + Ts)) * (PV - pvPrev);
		ELSE
			D := (Td / 10.0) / ((Td / 10.0) + Ts) * D - (Kp * Td / ((Td / 10.0) + Ts)) * (PV - pvPrev);
		END_IF
	ELSE
		D := 0.0;
	END_IF
	pvPrev := PV;

	(* ----- Hold: saida minima e integrador congelado ----- *)
	IF Hold THEN
		Out := OutMin;
		Saturated := FALSE;
		RETURN;
	END_IF

	(* ----- Integral com anti-windup (integracao condicional) ----- *)
	IF (Ti > 0.0) AND (Ts > 0.0) THEN
		IF NOT (((P + I + D) >= OutMax AND Error > 0.0) OR ((P + I + D) <= OutMin AND Error < 0.0)) THEN
			I := I + Kp * Ts / Ti * Error;
		END_IF
		I := LIMIT(OutMin, I, OutMax);
	ELSE
		I := 0.0;
	END_IF

	Out := LIMIT(OutMin, P + I + D, OutMax);
	Saturated := (Out <> (P + I + D));
END_FUNCTION_BLOCK

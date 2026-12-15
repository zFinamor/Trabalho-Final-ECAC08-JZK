(*
  Task SimPlanta - simulador da planta LCPIC para testes no ARsim.
  Classe Cyclic#4, executada ANTES da task Controle: substitui as entradas fisicas
  (que no ARsim ficam em zero) por valores calculados a partir das saidas do controle.

  SEGURANCA: so atua quando DiagCpuIsARsim() = TRUE. No CLP real nao escreve em nada.

  Usa exatamente os modelos do professor (1a ordem, sem tempo morto), nas unidades dele:
    Nivel:       L' = (KN * V - L) / TAUN              V  = tensao no inversor [V]
    Temperatura: T' = (KT * mA + TempAmb - T) / TAUT   mA = corrente na chave estatica [mA]
  SIM.Acel acelera o tempo da planta (o controle continua em tempo real).
*)
PROGRAM _CYCLIC
	IF SIM.Ativa THEN
		SIM.Acel := LIMIT(1.0, SIM.Acel, 100.0);
		dt := TS * SIM.Acel;

		(* Saidas do controle (ciclo anterior) em unidades de engenharia *)
		IF gDO_HabilitaInversor THEN
			vBomba := LIMIT(0.0, INT_TO_REAL(gAO_Inversor) / AFULL * V_FULL, V_FULL);
		ELSE
			vBomba := 0.0;
		END_IF
		maResist := LIMIT(0.0, INT_TO_REAL(gAO_ChaveEstatica) / AFULL * MA_FULL, MA_FULL);
		SIM.Bomba := vBomba / V_FULL * 100.0; (*% da tensao do inversor (0..10 V)*)
		SIM.Resistencia := maResist / MA_FULL * 100.0; (*% da corrente da chave (0..20 mA)*)

		(* Modelos de primeira ordem *)
		SIM.Nivel := SIM.Nivel + dt / TAUN * (KN * vBomba - SIM.Nivel);
		SIM.Nivel := LIMIT(0.0, SIM.Nivel, 32.0);
		SIM.Temp := SIM.Temp + dt / TAUT * (KT * maResist + SIM.TempAmb - SIM.Temp);
		SIM.Temp := LIMIT(0.0, SIM.Temp, 140.0);

		(* Entradas analogicas (conversao inversa da task Controle) *)
		bruto := (SIM.Nivel - NIVEL_B) / NIVEL_A;
		gAI_Nivel := REAL_TO_INT(LIMIT(0.0, bruto, AFULL));
		bruto := (SIM.Temp - TEMP_B) / TEMP_A;
		gAI_Temperatura := REAL_TO_INT(LIMIT(0.0, bruto, AFULL));
		gAI_Fluxo := REAL_TO_INT(vBomba / V_FULL * AFULL);

		(* Entradas digitais *)
		gDI_Emergencia := NOT SIM.Emergencia; (*botao NF: TRUE = normal*)
		gDI_ContatorGeral := TRUE;
	END_IF
END_PROGRAM

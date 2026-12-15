
PROGRAM _INIT
	(* So simula no ARsim. No CLP real esta task nao escreve em nada. *)
	SIM.Ativa := DiagCpuIsARsim();
	SIM.Acel := 1.0;
	SIM.Nivel := 0.0;
	SIM.TempAmb := 25.0;
	SIM.Temp := 25.0;
END_PROGRAM


PROGRAM _INIT
	(* Malhas desligadas ao iniciar *)
	OPC.Cmd_Bits := DWORD#0;

	(* Set points iniciais *)
	OPC.Par_SPNivel := 15.0; (*cm*)
	OPC.Par_SPTemp := 35.0; (*graus C*)

	malhaNivel := FALSE;
	malhaTemp := FALSE;
	gDO_HabilitaInversor := FALSE;
	gAO_Inversor := 0;
	gAO_ChaveEstatica := 0;
END_PROGRAM

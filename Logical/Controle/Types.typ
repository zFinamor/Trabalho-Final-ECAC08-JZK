(*
  Interface com o supervisorio (Elipse E3 via OPC UA): 8 variaveis.

  Os sinais booleanos sao empacotados em duas palavras de 32 bits (Cmd_Bits e Sts_Bits),
  lidas/escritas no E3 pelas propriedades Bit00..Bit31 do UaTag (E3 em modo Demo: max. 20 tags).
  O mapa de bits esta nas constantes CMD_xxx e STS_xxx de Variables.var.

  Cada membro de OPC vira um no OPC UA:  ns=6;s=::Controle:OPC.<membro>
*)
TYPE
	OPC_typ : 	STRUCT  (*8 variaveis expostas ao supervisorio*)
		Sts_Nivel : REAL; (*[R] Nivel [cm]*)
		Sts_Temperatura : REAL; (*[R] Temperatura [graus C]*)
		Sts_MVNivel : REAL; (*[R] Saida do controlador de nivel (bomba) [%]*)
		Sts_MVTemp : REAL; (*[R] Saida do controlador de temperatura (resistencia) [%]*)
		Sts_Bits : DWORD; (*[R] Estados e alarmes - ver constantes STS_xxx*)
		Cmd_Bits : DWORD; (*[W] Liga/desliga das malhas - ver constantes CMD_xxx*)
		Par_SPNivel : REAL; (*[W] Set point de nivel [cm] (0..24)*)
		Par_SPTemp : REAL; (*[W] Set point de temperatura [graus C] (0..48)*)
	END_STRUCT;
END_TYPE

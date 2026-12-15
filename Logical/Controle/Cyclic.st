(*
  Task Controle - Planta LCPIC (nivel + temperatura)  -  ECAC08
  Classe de tarefa: Cyclic#4 (100 ms)

  Requisitos da proposta:
    - Controle PI de nivel (bomba) e de temperatura (resistencia)
    - Temperatura so e controlada com nivel > 12 cm ........... permNivelTemp
    - Temperatura maxima 50 graus C ........................... tempAlta
    - Nivel > 25 cm desliga a bomba ........................... nivelAlto
    - Emergencia desliga todo o processo e gera alarme ........ emergencia
    - Aquecimento so com a bomba desligada .................... NOT bombaAtiva

  Liga/desliga: o supervisorio escreve os bits CMD_LIGA_xxx de OPC.Cmd_Bits. Na emergencia o
  CLP zera esses bits: as malhas ficam desligadas e o operador precisa religar pela tela.
*)
PROGRAM _CYCLIC
	(* ===== 1. Leitura e conversao dos sensores ===== *)
	nivel := NIVEL_A * INT_TO_REAL(gAI_Nivel) + NIVEL_B;
	IF nivel < 0.0 THEN
		nivel := 0.0;
	END_IF
	temp := TEMP_A * INT_TO_REAL(gAI_Temperatura) + TEMP_B;
	OPC.Sts_Nivel := nivel;
	OPC.Sts_Temperatura := temp;

	(* ===== 2. Emergencia (botao NF: contato aberto = emergencia) ===== *)
	emergencia := gDI_Emergencia;
	IF emergencia THEN
		OPC.Cmd_Bits := BitSet(OPC.Cmd_Bits, CMD_LIGA_NIVEL, FALSE);
		OPC.Cmd_Bits := BitSet(OPC.Cmd_Bits, CMD_LIGA_TEMP, FALSE);
	END_IF

	(* ===== 3. Liga/desliga das malhas pelo supervisorio ===== *)
	malhaNivel := BitGet(OPC.Cmd_Bits, CMD_LIGA_NIVEL) AND NOT emergencia;
	malhaTemp := BitGet(OPC.Cmd_Bits, CMD_LIGA_TEMP) AND NOT emergencia;
	(* Set points sem limite: valores acima de 25 cm / 50 graus C servem para testar os intertravamentos abaixo *)

	(* ===== 4. Condicoes de seguranca ===== *)
	(* Nivel alto: desliga a bomba acima de 25 cm, libera abaixo de 24 cm *)
	IF nivel > NIVEL_MAX_BOMBA THEN
		nivelAlto := TRUE;
	ELSIF nivel < NIVEL_REARME_BOMBA THEN
		nivelAlto := FALSE;
	END_IF

	(* Temperatura maxima: desliga o aquecimento em 50 graus C, libera abaixo de 48 graus C *)
	IF temp >= TEMP_MAX THEN
		tempAlta := TRUE;
	ELSIF temp < TEMP_REARME THEN
		tempAlta := FALSE;
	END_IF

	(* Aquecimento so com nivel > 12 cm *)
	IF nivel > NIVEL_MIN_AQUEC_LIGA THEN
		permNivelTemp := TRUE;
	ELSIF nivel <= NIVEL_MIN_AQUEC THEN
		permNivelTemp := FALSE;
	END_IF

	(* ===== 5. Malha de nivel (bomba) ===== *)
	bombaAtiva := malhaNivel AND NOT nivelAlto;

	pidNivel.Enable := malhaNivel;
	pidNivel.Hold := NOT bombaAtiva;
	pidNivel.SP := OPC.Par_SPNivel;
	pidNivel.PV := nivel;
	pidNivel.Kp := KP_NIVEL;
	pidNivel.Ti := TI_NIVEL;
	pidNivel.Td := 0.0;
	pidNivel.N := 10.0;
	pidNivel.OutMin := 0.0;
	pidNivel.OutMax := 100.0;
	pidNivel.Ts := TS;
	pidNivel();

	IF bombaAtiva THEN
		gDO_HabilitaInversor := TRUE;
		(* 0..100 % do PID -> 11000..32767 (~3,4..10 V): abaixo de 11000 a bomba nao vence a coluna d'agua *)
		gAO_Inversor := REAL_TO_INT(AO_BOMBA_MIN + pidNivel.Out / 100.0 * (AO_FULL - AO_BOMBA_MIN));
		OPC.Sts_MVNivel := pidNivel.Out;
	ELSE
		gDO_HabilitaInversor := FALSE;
		gAO_Inversor := 0;
		OPC.Sts_MVNivel := 0.0;
	END_IF

	(* ===== 6. Malha de temperatura (resistencia) ===== *)
	(* Aquecimento so com nivel > 12 cm, abaixo de 50 graus C e com a bomba DESLIGADA *)
	aquecAtivo := malhaTemp AND permNivelTemp AND NOT tempAlta AND NOT bombaAtiva;

	pidTemp.Enable := malhaTemp;
	pidTemp.Hold := NOT aquecAtivo;
	pidTemp.SP := OPC.Par_SPTemp;
	pidTemp.PV := temp;
	pidTemp.Kp := KP_TEMP;
	pidTemp.Ti := TI_TEMP;
	pidTemp.Td := 0.0;
	pidTemp.N := 10.0;
	pidTemp.OutMin := 0.0;
	pidTemp.OutMax := 100.0;
	pidTemp.Ts := TS;
	pidTemp();

	IF aquecAtivo THEN
		gAO_ChaveEstatica := REAL_TO_INT(pidTemp.Out / 100.0 * AO_FULL); (*0..100 % -> 0..20 mA*)
		OPC.Sts_MVTemp := pidTemp.Out;
	ELSE
		gAO_ChaveEstatica := 0;
		OPC.Sts_MVTemp := 0.0;
	END_IF

	(* ===== 7. Estados e alarmes para o supervisorio ===== *)
	bits := DWORD#0;
	bits := BitSet(bits, STS_MALHA_NIVEL, malhaNivel);
	bits := BitSet(bits, STS_MALHA_TEMP, malhaTemp);
	bits := BitSet(bits, STS_BOMBA, bombaAtiva);
	bits := BitSet(bits, STS_AQUEC, aquecAtivo);
	bits := BitSet(bits, STS_NIVEL_OK, permNivelTemp);
	bits := BitSet(bits, STS_ALM_EMERG, emergencia);
	bits := BitSet(bits, STS_ALM_NIVEL_ALTO, nivelAlto);
	bits := BitSet(bits, STS_ALM_TEMP_ALTA, tempAlta);
	bits := BitSet(bits, STS_ALM_NIVEL_BAIXO, malhaTemp AND NOT permNivelTemp);
	bits := BitSet(bits, STS_ALM_AQUEC_BOMBA, malhaTemp AND bombaAtiva);
	OPC.Sts_Bits := bits;
END_PROGRAM

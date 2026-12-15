(*
  Simulador da planta LCPIC para testes no ARsim (nao faz nada no CLP real).
  Exposto via OPC UA em ns=6;s=::SimPlanta:SIM.<membro> (nao e usado pelo Elipse).
*)
TYPE
	SimPlanta_typ : 	STRUCT  (*Comandos e estados do simulador*)
		Ativa : BOOL; (*TRUE = rodando no ARsim (somente leitura)*)
		Acel : REAL; (*Fator de aceleracao do tempo da planta, 1..100 (1 = tempo real)*)
		Nivel : REAL; (*Nivel simulado [cm] (pode ser escrito para forcar um valor)*)
		Temp : REAL; (*Temperatura simulada [graus C] (pode ser escrita para forcar um valor)*)
		TempAmb : REAL; (*Temperatura ambiente [graus C]*)
		Bomba : REAL; (*Tensao no inversor em % de 10 V (somente leitura)*)
		Resistencia : REAL; (*Corrente na chave em % de 20 mA (somente leitura)*)
		Emergencia : BOOL; (*TRUE = botao de emergencia pressionado*)
	END_STRUCT;
END_TYPE

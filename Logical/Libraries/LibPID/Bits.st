(*
  Funcoes de manipulacao de bits.
  Usadas para empacotar varios sinais booleanos em uma unica variavel de 32 bits,
  reduzindo o numero de tags OPC UA no supervisorio (Elipse E3 em modo Demo: max. 20 tags).
*)
FUNCTION BitGet
	BitGet := (Palavra AND SHL(DWORD#1, Bit)) <> DWORD#0;
END_FUNCTION

FUNCTION BitSet
	IF Valor THEN
		BitSet := Palavra OR SHL(DWORD#1, Bit);
	ELSE
		BitSet := Palavra AND NOT SHL(DWORD#1, Bit);
	END_IF
END_FUNCTION

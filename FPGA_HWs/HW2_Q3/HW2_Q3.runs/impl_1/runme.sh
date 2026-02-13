#!/bin/sh

# 
# Vivado(TM)
# runme.sh: a Vivado-generated Runs Script for UNIX
# Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
# 

echo "This script was generated under a different operating system."
echo "Please update the PATH and LD_LIBRARY_PATH variables below, before executing this script"
exit

if [ -z "$PATH" ]; then
  PATH=E:/X/Vivado/2020.2/ids_lite/ISE/bin/nt64;E:/X/Vivado/2020.2/ids_lite/ISE/lib/nt64:E:/X/Vivado/2020.2/bin
else
  PATH=E:/X/Vivado/2020.2/ids_lite/ISE/bin/nt64;E:/X/Vivado/2020.2/ids_lite/ISE/lib/nt64:E:/X/Vivado/2020.2/bin:$PATH
fi
export PATH

if [ -z "$LD_LIBRARY_PATH" ]; then
  LD_LIBRARY_PATH=
else
  LD_LIBRARY_PATH=:$LD_LIBRARY_PATH
fi
export LD_LIBRARY_PATH

HD_PWD='C:/Users/beta/OneDrive/Desktop/HW2_Q3/HW2_Q3.runs/impl_1'
cd "$HD_PWD"

HD_LOG=runme.log
/bin/touch $HD_LOG

ISEStep="./ISEWrap.sh"
EAStep()
{
     $ISEStep $HD_LOG "$@" >> $HD_LOG 2>&1
     if [ $? -ne 0 ]
     then
         exit
     fi
}

# pre-commands:
/bin/touch .init_design.begin.rst
EAStep vivado -log up_counter_4bit_always.vdi -applog -m64 -product Vivado -messageDb vivado.pb -mode batch -source up_counter_4bit_always.tcl -notrace



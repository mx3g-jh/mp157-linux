cmd_drivers/mailbox/built-in.o :=  arm-none-linux-gnueabihf-ld.bfd   -r -o drivers/mailbox/built-in.o drivers/mailbox/arm-smc-mbox.o drivers/mailbox/mailbox-uclass.o drivers/mailbox/stm32-ipcc.o 

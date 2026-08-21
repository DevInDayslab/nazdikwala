# Run in an elevated PowerShell window so your phone can reach the local backend.
netsh advfirewall firewall add rule name="Nazdikwala Backend 8080" dir=in action=allow protocol=TCP localport=8080

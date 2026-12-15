tokens = 0
multiplier = 1
def show_status(): print(f"\nTokens: {tokens}\nMultiplier: {multiplier}\n")
def handshake(): global tokens; tokens += 1 * multiplier; print(f"Handshake -> +{1 * multiplier} tokens")
def entropy(): global tokens; tokens += 2 * multiplier; print(f"Entropy -> +{2 * multiplier} tokens")
def chain_add(): global tokens; tokens += 3 * multiplier; print(f"Chain Add -> +{3 * multiplier} tokens")
def set_multiplier():
    global multiplier
    try:
        v = int(input("New multiplier: "))
        if v >= 1: multiplier = v; print(f"Multiplier set to {multiplier}")
        else: print("Multiplier must be >= 1")
    except ValueError: print("Not a valid number.")
def menu():
    while True:
        print("\n=== XYO.2 TOKEN ENGINE ===\n1) Handshake\n2) Entropy\n3) Chain Add\n4) Show Tokens\n5) Set Multiplier\n0) Exit")
        c = input("Select: ").strip()
        if c == "1": handshake()
        elif c == "2": entropy()
        elif c == "3": chain_add()
        elif c == "4": show_status()
        elif c == "5": set_multiplier()
        elif c == "0": break
        else: print("Invalid choice.")
if __name__ == "__main__": menu()

import tkinter as tk
from tkinter import ttk
import serial

# Set up serial communication
SERIAL_PORT = "/dev/ttyUSB0"  # Change to your actual port
BAUD_RATE = 115200

ser = serial.Serial(SERIAL_PORT, BAUD_RATE)


# Function to send command to ESP32
def send_command(command):
    if ser.is_open:
        ser.write(command.encode())


# Create the main window
root = tk.Tk()
root.title("Motor Control")
root.geometry("400x600")  # Adjusted to fit the number pad
root.config(bg="#f0f0f0")

# Track the currently active input field
active_entry = None
submit_command = None


# Function to handle number pad button click
def click(value):
    if active_entry:
        current = active_entry.get()
        if value == "-" and "-" in current:
            # Prevent multiple negative signs
            return
        elif value == "-" and current == "":
            # Allow "-" only as the first character
            active_entry.insert(0, "-")
        else:
            # Append the number or decimal point
            active_entry.insert(tk.END, value)


def clear():
    if active_entry:
        active_entry.delete(0, tk.END)


def delete():
    if active_entry:
        current = active_entry.get()
        active_entry.delete(len(current) - 1, tk.END)


def submit():
    if active_entry and submit_command:
        match submit_command:
            case None:
                print("None command invalid...")
            case "moveTo":
                move_to()
            case "setAccel":
                set_accel()
            case "setMaxSpeed":
                set_max_speed()
            case "servoGo":
                servo_go()
            case _:
                print(f"'{submit_command}' is an invalid command")


# Toggle the visibility of the number pad
def show_number_pad(entry, s):
    global active_entry
    active_entry = entry

    global submit_command
    submit_command = s

    number_pad_frame.place(relx=0.5, rely=0.75, anchor="center")  # Show the number pad
    number_pad_frame.lift()


def hide_number_pad():
    global active_entry
    active_entry = None
    global submit_command
    submit_command = None
    number_pad_frame.place_forget()


# Command functions


# Function to handle moveTo button click
def move_to():
    motor_number = motor_select.get()
    value = move_to_entry.get()
    try:
        value = int(value)
        command = f"moveTo {motor_number} {value}\n"
        send_command(command)
    except ValueError:
        print("Invalid input for moveTo")


# Function to handle setAccel button click
def set_accel():
    motor_number = motor_select.get()
    value = set_accel_entry.get()
    try:
        value = float(value)
        command = f"setAccel {motor_number} {value}\n"
        send_command(command)
    except ValueError:
        print("Invalid input for setAccel")


# Function to handle setMaxSpeed button click
def set_max_speed():
    motor_number = motor_select.get()
    value = set_max_speed_entry.get()
    try:
        value = float(value)
        command = f"setMaxSpeed {motor_number} {value}\n"
        send_command(command)
    except ValueError:
        print("Invalid input for setMaxSpeed")


def servo_go():
    motor_number = motor_select.get()
    value = servo_go_entry.get()
    try:
        value = int(value)
        command = f"servoGo {motor_number} {value}\n"
        send_command(command)
    except ValueError:
        print("Invalid input for servoGo")


# Function to handle stop button click
def stop():
    command = "stop\n"
    send_command(command)


# # Create widgets for the GUI
# motor_select_label = ttk.Label(root, text="Select Motor (1 or 2):", font=("Arial", 14))
# motor_select_label.grid(row=0, column=0, columnspan=2, pady=10, sticky="w")

# motor_select = ttk.Combobox(root, values=[1, 2], state="readonly", font=("Arial", 14))
# motor_select.grid(row=0, column=1, pady=10, sticky="ew")

# # moveTo controls
# move_to_label = ttk.Label(root, text="moveTo Value:", font=("Arial", 14))
# move_to_label.grid(row=1, column=0, pady=10, sticky="w")

# move_to_entry = ttk.Entry(root, font=("Arial", 14))
# move_to_entry.grid(row=1, column=1, pady=10, sticky="ew")
# move_to_entry.bind("<FocusIn>", lambda event: show_number_pad(move_to_entry, "moveTo"))

# move_to_button = ttk.Button(root, text="Move To", command=move_to)
# move_to_button.grid(row=1, column=2, pady=10)

# # setAccel controls
# set_accel_label = ttk.Label(root, text="setAccel Value:", font=("Arial", 14))
# set_accel_label.grid(row=2, column=0, pady=10, sticky="w")

# set_accel_entry = ttk.Entry(root, font=("Arial", 14))
# set_accel_entry.grid(row=2, column=1, pady=10, sticky="ew")
# set_accel_entry.bind(
#     "<FocusIn>", lambda event: show_number_pad(set_accel_entry, "setAccel")
# )

# set_accel_button = ttk.Button(root, text="Set Accel", command=set_accel)
# set_accel_button.grid(row=2, column=2, pady=10)

# # setMaxSpeed controls
# set_max_speed_label = ttk.Label(root, text="setMaxSpeed Value:", font=("Arial", 14))
# set_max_speed_label.grid(row=3, column=0, pady=10, sticky="w")

# set_max_speed_entry = ttk.Entry(root, font=("Arial", 14))
# set_max_speed_entry.grid(row=3, column=1, pady=10, sticky="ew")
# set_max_speed_entry.bind(
#     "<FocusIn>", lambda event: show_number_pad(set_max_speed_entry, "setMaxSpeed")
# )

# set_max_speed_button = ttk.Button(root, text="Set Max Speed", command=set_max_speed)
# set_max_speed_button.grid(row=3, column=2, pady=10)

# # servoGo controls
# servo_go_label = ttk.Label(root, text="servoGo Value:", font=("Arial", 14))
# servo_go_label.grid(row=4, column=0, pady=10, sticky="w")

# servo_go_entry = ttk.Entry(root, font=("Arial", 14))
# servo_go_entry.grid(row=4, column=1, pady=10, sticky="ew")
# servo_go_entry.bind(
#     "<FocusIn>", lambda event: show_number_pad(servo_go_entry, "servoGo")
# )

# servo_go_button = ttk.Button(root, text="Set Max Speed", command=servo_go)
# servo_go_button.grid(row=4, column=2, pady=10)

# # Stop button
# stop_button = ttk.Button(root, text="Stop", command=stop)
# stop_button.grid(row=5, column=0, columnspan=3, pady=20)

# Create widgets for the GUI
motor_select_label = ttk.Label(
    root, text="Select Motor (1, 2, or 3):", font=("Arial", 14)
)
motor_select_label.grid(row=0, column=0, columnspan=2, pady=10, sticky="w")

motor_select = ttk.Combobox(
    root, values=[1, 2, 3], state="readonly", font=("Arial", 14)
)
motor_select.grid(row=0, column=1, pady=10, sticky="ew")


# Define control labels, entries, and buttons for moveTo, setAccel, setMaxSpeed, and servoGo
def create_control(label_text, row, command_name, command_func):
    label = ttk.Label(root, text=f"{label_text} Value:", font=("Arial", 14))
    label.grid(row=row, column=0, pady=10, sticky="w")

    entry = ttk.Entry(root, font=("Arial", 14))
    entry.grid(row=row, column=1, pady=10, sticky="ew")
    entry.bind("<FocusIn>", lambda event: show_number_pad(entry, command_name))

    button = ttk.Button(root, text=label_text, command=command_func)
    button.grid(row=row, column=2, pady=10)

    return entry


move_to_entry = create_control("Move To", 1, "moveTo", move_to)
set_accel_entry = create_control("Set Accel", 2, "setAccel", set_accel)
set_max_speed_entry = create_control("Set Max Speed", 3, "setMaxSpeed", set_max_speed)
servo_go_entry = create_control("Servo Go", 4, "servoGo", servo_go)

# Stop button
stop_button = ttk.Button(root, text="Stop", command=stop)
stop_button.grid(row=5, column=0, columnspan=3, pady=20)

# Number pad frame
number_pad_frame = tk.Frame(root, bg="#d9d9d9", bd=2, relief="ridge")

# Number pad buttons layout (including "-", Clear, Delete, Close, and Enter)
number_pad_buttons = [
    ("7", 0, 0),
    ("8", 0, 1),
    ("9", 0, 2),
    ("4", 1, 0),
    ("5", 1, 1),
    ("6", 1, 2),
    ("1", 2, 0),
    ("2", 2, 1),
    ("3", 2, 2),
    ("0", 3, 0),
    (".", 3, 1),
    ("-", 3, 2),
    ("Clear", 0, 3),
    ("Delete", 1, 3),
    ("Close", 2, 3),
    ("Enter", 3, 3),  # Buttons on the right
]

# Create a style object
style = ttk.Style()

# Configure custom button styles
style.configure(
    "Submit.TButton",
    font=("Arial", 14),
    padding=10,
    relief="flat",
    background="#4CAF50",  # Green for Submit button
    foreground="white",
)

style.configure(
    "Delete.TButton",
    font=("Arial", 14),
    padding=10,
    relief="flat",
    background="#f44336",  # Red for Delete button
    foreground="white",
)

style.configure(
    "Clear.TButton",
    font=("Arial", 14),
    padding=10,
    relief="flat",
    background="#FFEB3B",  # Yellow for Clear button
    foreground="black",
)

style.configure(
    "Close.TButton",
    font=("Arial", 14),
    padding=10,
    relief="flat",
    background="#9E9E9E",  # Gray for Close button
    foreground="white",
)


# Create the number pad buttons dynamically
for text, row, col in number_pad_buttons:
    if text == "Clear":
        btn = ttk.Button(
            number_pad_frame, text=text, style="Clear.TButton", command=clear
        )
    elif text == "Delete":
        btn = ttk.Button(
            number_pad_frame, text=text, style="Delete.TButton", command=delete
        )
    elif text == "Close":
        btn = ttk.Button(
            number_pad_frame, text=text, style="Close.TButton", command=hide_number_pad
        )
    elif text == "Enter":
        btn = ttk.Button(
            number_pad_frame, text=text, style="Submit.TButton", command=submit
        )
    else:
        btn = ttk.Button(number_pad_frame, text=text, command=lambda t=text: click(t))
    btn.grid(row=row, column=col, padx=5, pady=5)


# Function to hide the number pad
def hide_number_pad():
    number_pad_frame.grid_forget()  # Hide the number pad
    if active_entry:
        active_entry.config(state=tk.NORMAL)  # Re-enable the input field


# Hide the number pad initially
hide_number_pad()

# Start the GUI loop
root.mainloop()

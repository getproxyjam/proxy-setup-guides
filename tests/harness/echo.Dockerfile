FROM python:3.14-slim
COPY echo.py /echo.py
CMD ["python3", "-I", "/echo.py"]
